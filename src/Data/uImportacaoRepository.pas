unit uImportacaoRepository;

interface

uses
  System.SysUtils, Data.DB, FireDAC.Comp.Client;

type
  TImportacaoRepository = class
  private
    FConexao: TFDConnection;
    function NovaQuery(const ASql: string): TFDQuery;
    function ProximoId(const AGerador: string): Integer;
    function BuscarId(const ASql: string; ACodPortal: Integer): Integer;
  public
    constructor Create(AConexao: TFDConnection);

    procedure IniciarTransacao;
    procedure ConfirmarTransacao;
    procedure DesfazerTransacao;
    function EmTransacao: Boolean;

    function IniciarTentativa(ACodPedidoPortal, AOrigemId: Integer): Integer;
    procedure FinalizarTentativa(AId: Integer;
      const AStatus, AMensagem: string);


    function PedidoJaImportado(ACodPortal: Integer): Boolean;
    function BuscarPedidoId(ACodPortal: Integer): Integer;
    function BuscarClienteId(ACodPortal: Integer): Integer;
    function BuscarProdutoId(ACodPortal: Integer): Integer;
    function EstoqueDisponivel(AProdutoId: Integer): Integer;

    function ReservarEstoque(AProdutoId, AQuantidade: Integer): Boolean;
    function InserirPedido(ACodPortal, AClienteId: Integer;
      ATotal: Currency): Integer;
    procedure InserirItem(APedidoId, ASequencia, AProdutoId,
      AQuantidade: Integer; APreco, ATotal: Currency);
    function DescricaoProduto(AProdutoId: Integer): string;
  end;

implementation

constructor TImportacaoRepository.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
end;

function TImportacaoRepository.NovaQuery(const ASql: string): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := FConexao;
  Result.SQL.Text := ASql;
end;

function TImportacaoRepository.ProximoId(const AGerador: string): Integer;
var
  Qry: TFDQuery;
begin
  // AGerador vem sempre de constantes do próprio código (GEN_PEDIDO etc.)
  Qry := NovaQuery('SELECT NEXT VALUE FOR ' + AGerador +
    ' AS NOVO_ID FROM RDB$DATABASE');
  try
    Qry.Open;
    Result := Qry.FieldByName('NOVO_ID').AsInteger;
  finally
    Qry.Free;
  end;
end;

function TImportacaoRepository.BuscarId(const ASql: string;
  ACodPortal: Integer): Integer;
var
  Qry: TFDQuery;
begin
  Qry := NovaQuery(ASql);
  try
    Qry.ParamByName('COD').AsInteger := ACodPortal;
    Qry.Open;
    if Qry.IsEmpty then
      Result := 0
    else
      Result := Qry.Fields[0].AsInteger;
  finally
    Qry.Free;
  end;
end;

procedure TImportacaoRepository.IniciarTransacao;
begin
  FConexao.StartTransaction;
end;

procedure TImportacaoRepository.ConfirmarTransacao;
begin
  FConexao.Commit;
end;

function TImportacaoRepository.DescricaoProduto(AProdutoId: Integer): string;
var
  Qry: TFDQuery;
begin
  Qry := NovaQuery('SELECT DESCRICAO FROM PRODUTO WHERE ID = :ID');
  try
    Qry.ParamByName('ID').AsInteger := AProdutoId;
    Qry.Open;
    if Qry.IsEmpty then
      Result := ''
    else
      Result := Qry.Fields[0].AsString;
  finally
    Qry.Free;
  end;
end;

procedure TImportacaoRepository.DesfazerTransacao;
begin
  FConexao.Rollback;
end;

function TImportacaoRepository.IniciarTentativa(ACodPedidoPortal,
  AOrigemId: Integer): Integer;
var
  Qry: TFDQuery;
begin
  Result := ProximoId('GEN_TENTATIVA');
  Qry := NovaQuery(
    'INSERT INTO IMPORTACAO_TENTATIVA ' +
    '(ID, COD_PEDIDO_PORTAL, INICIO, STATUS, TENTATIVA_ORIGEM_ID) ' +
    'VALUES (:ID, :COD, CURRENT_TIMESTAMP, ''EM_ANDAMENTO'', :ORIGEM)');
  try
    Qry.ParamByName('ID').AsInteger := Result;
    Qry.ParamByName('COD').AsInteger := ACodPedidoPortal;
    if AOrigemId > 0 then
      Qry.ParamByName('ORIGEM').AsInteger := AOrigemId
    else
    begin
      Qry.ParamByName('ORIGEM').DataType := ftInteger;
      Qry.ParamByName('ORIGEM').Clear;   // grava NULL
    end;
    Qry.ExecSQL;
  finally
    Qry.Free;
  end;
end;

procedure TImportacaoRepository.FinalizarTentativa(AId: Integer;
  const AStatus, AMensagem: string);
var
  Qry: TFDQuery;
  Msg: string;
begin
  Msg := Copy(Trim(AMensagem), 1, 500);   // a coluna aceita até 500
  if Msg = '' then
    Msg := 'Sem detalhes.';               // MENSAGEM é obrigatória ao finalizar
  Qry := NovaQuery(
    'UPDATE IMPORTACAO_TENTATIVA ' +
    'SET STATUS = :STATUS, FIM = CURRENT_TIMESTAMP, MENSAGEM = :MSG ' +
    'WHERE ID = :ID');
  try
    Qry.ParamByName('STATUS').AsString := AStatus;
    Qry.ParamByName('MSG').AsString := Msg;
    Qry.ParamByName('ID').AsInteger := AId;
    Qry.ExecSQL;
  finally
    Qry.Free;
  end;
end;

function TImportacaoRepository.PedidoJaImportado(ACodPortal: Integer): Boolean;
begin
  Result := BuscarPedidoId(ACodPortal) > 0;
end;

function TImportacaoRepository.BuscarClienteId(ACodPortal: Integer): Integer;
begin
  Result := BuscarId('SELECT ID FROM CLIENTE WHERE COD_PORTAL = :COD',
    ACodPortal);
end;

function TImportacaoRepository.BuscarPedidoId(ACodPortal: Integer): Integer;
begin
  Result := BuscarId('SELECT ID FROM PEDIDO WHERE COD_PORTAL = :COD',
    ACodPortal);
end;

function TImportacaoRepository.BuscarProdutoId(ACodPortal: Integer): Integer;
begin
  Result := BuscarId('SELECT ID FROM PRODUTO WHERE COD_PORTAL = :COD',
    ACodPortal);
end;

function TImportacaoRepository.EmTransacao: Boolean;
begin
  Result := FConexao.InTransaction;
end;

function TImportacaoRepository.EstoqueDisponivel(AProdutoId: Integer): Integer;
var
  Qry: TFDQuery;
begin
  Qry := NovaQuery(
    'SELECT QTD_FISICA - QTD_RESERVADA FROM ESTOQUE WHERE PRODUTO_ID = :ID');
  try
    Qry.ParamByName('ID').AsInteger := AProdutoId;
    Qry.Open;
    if Qry.IsEmpty then
      Result := 0          // produto sem linha de estoque = nada disponível
    else
      Result := Qry.Fields[0].AsInteger;
  finally
    Qry.Free;
  end;
end;

function TImportacaoRepository.ReservarEstoque(AProdutoId,
  AQuantidade: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  // A conferência do saldo e a reserva acontecem no MESMO comando,
  // então dois usuários não conseguem reservar o mesmo estoque.
  Qry := NovaQuery(
    'UPDATE ESTOQUE SET QTD_RESERVADA = QTD_RESERVADA + :QTD ' +
    'WHERE PRODUTO_ID = :PRODUTO ' +
    'AND (QTD_FISICA - QTD_RESERVADA) >= :QTD');
  try
    Qry.ParamByName('QTD').AsInteger := AQuantidade;
    Qry.ParamByName('PRODUTO').AsInteger := AProdutoId;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;   // 0 linhas = não havia saldo suficiente
  finally
    Qry.Free;
  end;
end;

function TImportacaoRepository.InserirPedido(ACodPortal,
  AClienteId: Integer; ATotal: Currency): Integer;
var
  Qry: TFDQuery;
begin
  Result := ProximoId('GEN_PEDIDO');
  Qry := NovaQuery(
    'INSERT INTO PEDIDO ' +
    '(ID, COD_PORTAL, CLIENTE_ID, DATA_IMPORTACAO, TOTAL_LIQUIDO) ' +
    'VALUES (:ID, :COD, :CLIENTE, CURRENT_TIMESTAMP, :TOTAL)');
  try
    Qry.ParamByName('ID').AsInteger := Result;
    Qry.ParamByName('COD').AsInteger := ACodPortal;
    Qry.ParamByName('CLIENTE').AsInteger := AClienteId;
    Qry.ParamByName('TOTAL').AsCurrency := ATotal;
    Qry.ExecSQL;
  finally
    Qry.Free;
  end;
end;

procedure TImportacaoRepository.InserirItem(APedidoId, ASequencia,
  AProdutoId, AQuantidade: Integer; APreco, ATotal: Currency);
var
  Qry: TFDQuery;
begin
  Qry := NovaQuery(
    'INSERT INTO PEDIDO_ITEM ' +
    '(PEDIDO_ID, SEQUENCIA, PRODUTO_ID, QUANTIDADE, ' +
    ' PRECO_UNITARIO, TOTAL_LIQUIDO) ' +
    'VALUES (:PEDIDO, :SEQ, :PRODUTO, :QTD, :PRECO, :TOTAL)');
  try
    Qry.ParamByName('PEDIDO').AsInteger := APedidoId;
    Qry.ParamByName('SEQ').AsInteger := ASequencia;
    Qry.ParamByName('PRODUTO').AsInteger := AProdutoId;
    Qry.ParamByName('QTD').AsInteger := AQuantidade;
    Qry.ParamByName('PRECO').AsCurrency := APreco;
    Qry.ParamByName('TOTAL').AsCurrency := ATotal;
    Qry.ExecSQL;
  finally
    Qry.Free;
  end;
end;

end.
