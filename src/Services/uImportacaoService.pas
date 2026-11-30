unit uImportacaoService;

interface

uses
  System.SysUtils, System.Generics.Collections,
  uPortalClient, uCarrinho, uImportacaoRepository;

const
  // Valores aceitos pela coluna STATUS de IMPORTACAO_TENTATIVA
  STATUS_IMPORTADO            = 'IMPORTADO';
  STATUS_JA_IMPORTADO         = 'JA_IMPORTADO';
  STATUS_NAO_ENCONTRADO       = 'NAO_ENCONTRADO';
  STATUS_FALHA_AUTENTICACAO   = 'FALHA_AUTENTICACAO';
  STATUS_FALHA_API            = 'FALHA_API';
  STATUS_REJEITADO_CADASTRO   = 'REJEITADO_CADASTRO';
  STATUS_ESTOQUE_INSUFICIENTE = 'ESTOQUE_INSUFICIENTE';
  STATUS_FALHA_GRAVACAO       = 'FALHA_GRAVACAO';

type
  TResultadoImportacao = record
    TentativaId: Integer;
    Status: string;
    Mensagem: string;
    Sucesso: Boolean;
  end;

  // Quantidade TOTAL pedida de um produto (soma de todas as linhas dele)
  TReservaProduto = record
    ProdutoId: Integer;   // ID interno
    CodPortal: Integer;   // código do portal
    Quantidade: Integer;
  end;

  TImportacaoService = class
  private
    FPortal: TPortalClient;            // emprestado: quem criou é quem libera
    FRepo: TImportacaoRepository;      // idem
    FEtapa: string;                    // etapa em andamento (para identificar erros)
    function ValidarCadastros(ACarrinho: TCarrinho; out AClienteId: Integer;
      out AProdutoIds: TArray<Integer>; out AMensagem: string): Boolean;
    function SomarPorProduto(ACarrinho: TCarrinho;
      const AProdutoIds: TArray<Integer>): TList<TReservaProduto>;
    procedure Gravar(ACarrinho: TCarrinho; AClienteId: Integer;
      const AProdutoIds: TArray<Integer>; out AStatus, AMensagem: string);
    procedure Processar(ACodPedido: Integer; out AStatus, AMensagem: string);
  public
    constructor Create(APortal: TPortalClient; ARepo: TImportacaoRepository);
    // AOrigemId > 0 indica que é uma nova tentativa de uma anterior
    function Importar(ACodPedido: Integer;
      AOrigemId: Integer = 0): TResultadoImportacao;
  end;

// Lê, na mensagem de uma rejeição por cadastro, o código do portal do
// cliente ausente. Devolve 0 quando a mensagem não cita cliente ausente.
function ClienteAusenteDaMensagem(const AMensagem: string): Integer;

implementation

uses
  System.Generics.Defaults;

const
  ETAPA_PORTAL = 'consulta ao portal';
  ETAPA_JSON   = 'leitura do JSON do pedido';

function ClienteAusenteDaMensagem(const AMensagem: string): Integer;
const
  // formato atual e formato antigo (tentativas anteriores ao Lote 1)
  PREFIXOS: array[0..1] of string =
    ('Cliente do portal ', 'Cliente com Código Portal ');
var
  I, Posicao, Fim: Integer;
  Digitos: string;
begin
  Result := 0;
  for I := Low(PREFIXOS) to High(PREFIXOS) do
  begin
    Posicao := Pos(PREFIXOS[I], AMensagem);
    if Posicao > 0 then
    begin
      Fim := Posicao + Length(PREFIXOS[I]);
      Digitos := '';
      while (Fim <= Length(AMensagem)) and
            CharInSet(AMensagem[Fim], ['0'..'9']) do
      begin
        Digitos := Digitos + AMensagem[Fim];
        Inc(Fim);
      end;
      Result := StrToIntDef(Digitos, 0);
      Exit;
    end;
  end;
end;

constructor TImportacaoService.Create(APortal: TPortalClient;
  ARepo: TImportacaoRepository);
begin
  inherited Create;
  FPortal := APortal;
  FRepo := ARepo;
end;

function TImportacaoService.ValidarCadastros(ACarrinho: TCarrinho;
  out AClienteId: Integer; out AProdutoIds: TArray<Integer>;
  out AMensagem: string): Boolean;
var
  I, Cod: Integer;
  Faltantes: TList<Integer>;
  ListaFaltantes: string;
  SemCliente: Boolean;
begin
  AMensagem := '';
  AClienteId := FRepo.BuscarClienteId(ACarrinho.UserId);
  SemCliente := AClienteId = 0;

  // Procura TODOS os produtos (cada código ausente aparece uma vez só)
  SetLength(AProdutoIds, ACarrinho.Itens.Count);
  Faltantes := TList<Integer>.Create;
  try
    for I := 0 to ACarrinho.Itens.Count - 1 do
    begin
      Cod := ACarrinho.Itens[I].ProdutoCodPortal;
      AProdutoIds[I] := FRepo.BuscarProdutoId(Cod);
      if (AProdutoIds[I] = 0) and not Faltantes.Contains(Cod) then
        Faltantes.Add(Cod);
    end;

    if SemCliente or (Faltantes.Count > 0) then
    begin
      AMensagem := Format('Pedido %d rejeitado.', [ACarrinho.CodPortal]);
      if SemCliente then
        AMensagem := AMensagem +
          Format(' Cliente do portal %d sem cadastro.', [ACarrinho.UserId]);

      if Faltantes.Count > 0 then
      begin
        ListaFaltantes := '';
        for Cod in Faltantes do
        begin
          if ListaFaltantes <> '' then
            ListaFaltantes := ListaFaltantes + ', ';
          ListaFaltantes := ListaFaltantes + Cod.ToString;
        end;
        if Faltantes.Count = 1 then
          AMensagem := AMensagem + ' Produto do portal ' + ListaFaltantes +
            ' sem cadastro.'
        else
          AMensagem := AMensagem + ' Produtos do portal ' + ListaFaltantes +
            ' sem cadastro.';
      end;

      if SemCliente and (Faltantes.Count > 0) then
        AMensagem := AMensagem + ' Cadastre o cliente, vincule esses códigos ' +
          'a produtos no ERP e prepare o estoque; depois use Tentar novamente.'
      else if SemCliente then
        AMensagem := AMensagem + ' Cadastre o cliente e use Tentar novamente.'
      else if Faltantes.Count = 1 then
        AMensagem := AMensagem + ' Após vincular esse código a um produto no ' +
          'ERP e preparar seu estoque, use Tentar novamente.'
      else
        AMensagem := AMensagem + ' Após vincular esses códigos a produtos no ' +
          'ERP e preparar seus estoques, use Tentar novamente.';
    end;
  finally
    Faltantes.Free;
  end;

  Result := AMensagem = '';
end;

// Soma as quantidades das linhas que são do mesmo produto
function TImportacaoService.SomarPorProduto(ACarrinho: TCarrinho;
  const AProdutoIds: TArray<Integer>): TList<TReservaProduto>;
var
  I, J: Integer;
  Item: TItemCarrinho;
  R: TReservaProduto;
  Achou: Boolean;
begin
  Result := TList<TReservaProduto>.Create;
  for I := 0 to ACarrinho.Itens.Count - 1 do
  begin
    Item := ACarrinho.Itens[I];
    Achou := False;
    for J := 0 to Result.Count - 1 do
      if Result[J].ProdutoId = AProdutoIds[I] then
      begin
        R := Result[J];
        R.Quantidade := R.Quantidade + Item.Quantidade;
        Result[J] := R;
        Achou := True;
        Break;
      end;
    if not Achou then
    begin
      R.ProdutoId := AProdutoIds[I];
      R.CodPortal := Item.ProdutoCodPortal;
      R.Quantidade := Item.Quantidade;
      Result.Add(R);
    end;
  end;

  Result.Sort(TComparer<TReservaProduto>.Construct(
    function(const A, B: TReservaProduto): Integer
    begin
      Result := A.ProdutoId - B.ProdutoId;
    end));
end;

procedure TImportacaoService.Gravar(ACarrinho: TCarrinho;
  AClienteId: Integer; const AProdutoIds: TArray<Integer>;
  out AStatus, AMensagem: string);
var
  I, PedidoId: Integer;
  Item: TItemCarrinho;
  Reservas: TList<TReservaProduto>;
  R: TReservaProduto;
  Faltas: string;
begin
  Faltas := '';
  Reservas := SomarPorProduto(ACarrinho, AProdutoIds);
  try
    FRepo.IniciarTransacao;
    try
      // 1) Reserva a quantidade TOTAL de cada produto (tudo ou nada)
      for R in Reservas do
      begin
        FEtapa := Format('reserva de estoque do produto do portal %d',
          [R.CodPortal]);
        if not FRepo.ReservarEstoque(R.ProdutoId, R.Quantidade) then
          Faltas := Faltas + Format(
            ' Produto %d (%s, código do portal %d): solicitado %d, disponível %d.',
            [R.ProdutoId, FRepo.DescricaoProduto(R.ProdutoId), R.CodPortal,
             R.Quantidade, FRepo.EstoqueDisponivel(R.ProdutoId)]);
      end;

      if Faltas <> '' then
      begin
        // Alguma reserva falhou: desfaz TUDO, inclusive as que deram certo
        FRepo.DesfazerTransacao;
        AStatus := STATUS_ESTOQUE_INSUFICIENTE;
        AMensagem := Format('Pedido %d rejeitado por estoque insuficiente.',
          [ACarrinho.CodPortal]) + Faltas +
          ' Após ajustar o estoque, use Tentar novamente.';
        Exit;
      end;

      // 2) Grava o pedido e os itens
      FEtapa := 'gravação do cabeçalho do pedido';
      PedidoId := FRepo.InserirPedido(ACarrinho.CodPortal, AClienteId,
        ACarrinho.TotalLiquido);
      for I := 0 to ACarrinho.Itens.Count - 1 do
      begin
        Item := ACarrinho.Itens[I];
        FEtapa := Format('gravação do item %d do pedido', [Item.Sequencia]);
        FRepo.InserirItem(PedidoId, Item.Sequencia, AProdutoIds[I],
          Item.Quantidade, Item.PrecoUnitario, Item.TotalLiquido);
      end;

      FEtapa := 'confirmação da transação';
      FRepo.ConfirmarTransacao;
      AStatus := STATUS_IMPORTADO;
      AMensagem := Format('Pedido %d importado como venda %d: %d itens, ' +
        'total líquido %s. Reservas confirmadas.',
        [ACarrinho.CodPortal, PedidoId, ACarrinho.Itens.Count,
         CurrToStrF(ACarrinho.TotalLiquido, ffFixed, 2)]);
    except
      on E: Exception do
      begin
        if FRepo.EmTransacao then
          FRepo.DesfazerTransacao;
        // Duas execuções ao mesmo tempo? O índice único do banco barrou a segunda.
        PedidoId := FRepo.BuscarPedidoId(ACarrinho.CodPortal);
        if PedidoId > 0 then
        begin
          AStatus := STATUS_JA_IMPORTADO;
          AMensagem := Format('O pedido %d já está gravado como venda %d ' +
            '(importado por outra execução). Nada foi alterado por esta tentativa.',
            [ACarrinho.CodPortal, PedidoId]);
        end
        else
        begin
          AStatus := STATUS_FALHA_GRAVACAO;
          AMensagem := Format('Pedido %d: erro do banco na etapa "%s"; a ' +
            'transação foi revertida e nada foi gravado. Detalhe: %s',
            [ACarrinho.CodPortal, FEtapa, E.Message]);
        end;
      end;
    end;
  finally
    Reservas.Free;
  end;
end;

procedure TImportacaoService.Processar(ACodPedido: Integer;
  out AStatus, AMensagem: string);
var
  Json: string;
  Carrinho: TCarrinho;
  ClienteId, PedidoId: Integer;
  ProdutoIds: TArray<Integer>;
begin
  // 1) Já importado? Nem precisa chamar o portal.
  FEtapa := 'verificação de pedido já importado';
  PedidoId := FRepo.BuscarPedidoId(ACodPedido);
  if PedidoId > 0 then
  begin
    AStatus := STATUS_JA_IMPORTADO;
    AMensagem := Format('O pedido %d já está gravado como venda %d. Nada foi ' +
      'alterado: o pedido e suas reservas foram preservados.',
      [ACodPedido, PedidoId]);
    Exit;
  end;

  // 2) Consulta o portal (login e renovação de sessão ficam dentro dele)
  FEtapa := ETAPA_PORTAL;
  case FPortal.ConsultarVenda(ACodPedido, Json, AMensagem) of
    rpOk:
      ;
    rpNaoEncontrado:
      begin
        AStatus := STATUS_NAO_ENCONTRADO;
        Exit;
      end;
    rpFalhaAutenticacao:
      begin
        AStatus := STATUS_FALHA_AUTENTICACAO;
        Exit;
      end;
  else
    AStatus := STATUS_FALHA_API;
    Exit;
  end;

  // 3) Converte o JSON
  FEtapa := ETAPA_JSON;
  if not TCarrinho.TentarLer(Json, Carrinho, AMensagem) then
  begin
    AStatus := STATUS_FALHA_API;
    AMensagem := Format('Pedido %d: resposta inválida do portal. %s',
      [ACodPedido, AMensagem]);
    Exit;
  end;
  try
    if Carrinho.CodPortal <> ACodPedido then
    begin
      AStatus := STATUS_FALHA_API;
      AMensagem := Format('Resposta inválida do portal: devolveu o pedido %d ' +
        'em vez do %d.', [Carrinho.CodPortal, ACodPedido]);
      Exit;
    end;

    // 4) Cliente e produtos precisam estar cadastrados (nada é criado aqui)
    FEtapa := 'validação de cadastros';
    if not ValidarCadastros(Carrinho, ClienteId, ProdutoIds, AMensagem) then
    begin
      AStatus := STATUS_REJEITADO_CADASTRO;
      Exit;
    end;

    // 5) Reserva o estoque e grava, em uma transação
    Gravar(Carrinho, ClienteId, ProdutoIds, AStatus, AMensagem);
  finally
    Carrinho.Free;
  end;
end;

function TImportacaoService.Importar(ACodPedido: Integer;
  AOrigemId: Integer): TResultadoImportacao;
var
  TentativaId: Integer;
  Status, Mensagem: string;
begin
  FEtapa := '';
  // A tentativa é registrada ANTES de tudo e já confirmada no banco
  TentativaId := FRepo.IniciarTentativa(ACodPedido, AOrigemId);
  try
    Processar(ACodPedido, Status, Mensagem);
  except
    on E: Exception do
    begin
      if (FEtapa = ETAPA_PORTAL) or (FEtapa = ETAPA_JSON) then
        Status := STATUS_FALHA_API
      else
        Status := STATUS_FALHA_GRAVACAO;
      Mensagem := Format('Pedido %d: erro inesperado na etapa "%s": %s',
        [ACodPedido, FEtapa, E.Message]);
    end;
  end;

  // Toda tentativa termina com status, data de fim e mensagem
  FRepo.FinalizarTentativa(TentativaId, Status, Mensagem);
  Result.TentativaId := TentativaId;
  Result.Status := Status;
  Result.Mensagem := Mensagem;
  Result.Sucesso := Status = STATUS_IMPORTADO;
end;

end.
