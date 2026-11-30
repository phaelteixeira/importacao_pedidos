unit uFrameImportar;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, FireDAC.Stan.Intf,
  FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error, FireDAC.DatS,
  FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  Data.DB, Vcl.Grids, Vcl.DBGrids, Vcl.StdCtrls, Vcl.ExtCtrls,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client, uImportacaoService;

type
  TFrameImportar = class(TFrame)
    qryRecentes: TFDQuery;
    dsRecentes: TDataSource;
    pnlEntrada: TPanel;
    lblTitulo: TLabel;
    lblPedido: TLabel;
    edtPedido: TEdit;
    btnImportar: TButton;
    pnlResultado: TPanel;
    lblStatus: TLabel;
    lblTentativa: TLabel;
    memResultado: TMemo;
    lblOrientacao: TLabel;
    lblRecentes: TLabel;
    gridRecentes: TDBGrid;
    btnConsultar: TButton;
    procedure edtPedidoKeyPress(Sender: TObject; var Key: Char);
    procedure btnImportarClick(Sender: TObject);
    procedure btnConsultarClick(Sender: TObject);
  private
    { Private declarations }
    procedure CarregarRecentes;
    function TextoStatus(const AStatus: string): string;
    function Orientacao(const AStatus: string): string;
    procedure MostrarResultado(const ARes: TResultadoImportacao);
  public
    { Public declarations }
    procedure Iniciar;
  end;

implementation

{$R *.dfm}

uses DM_Con, uServicos, uFrmPedidoConsulta;

{ TFrameImportar }

procedure TFrameImportar.edtPedidoKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    btnImportarClick(Sender);
  end;
end;

procedure TFrameImportar.Iniciar;
begin
  edtPedido.Clear;
  lblStatus.Caption := '';
  lblTentativa.Caption := '';
  memResultado.Clear;
  lblOrientacao.Caption := '';
  CarregarRecentes;
  if edtPedido.CanFocus then
    edtPedido.SetFocus;
end;

procedure TFrameImportar.btnConsultarClick(Sender: TObject);
var
  CodPedido: Integer;
begin
  if not TryStrToInt(Trim(edtPedido.Text), CodPedido) or (CodPedido <= 0) then
  begin
    ShowMessage('Informe o número do pedido: um número inteiro positivo.');
    if edtPedido.CanFocus then
      edtPedido.SetFocus;
    Exit;
  end;
  TFrmPedidoConsulta.Exibir(qryRecentes.Connection as TFDConnection, CodPedido);
end;

procedure TFrameImportar.btnImportarClick(Sender: TObject);
var
  CodPedido: Integer;
  Res: TResultadoImportacao;
begin
  // Número inválido: só avisa, não gera tentativa
  if not TryStrToInt(Trim(edtPedido.Text), CodPedido) or (CodPedido <= 0) then
  begin
    ShowMessage('Informe o número do pedido: um número inteiro positivo.');
    if edtPedido.CanFocus then
      edtPedido.SetFocus;
    Exit;
  end;

  btnImportar.Enabled := False;      // evita clique duplo durante a importação
  lblStatus.Font.Color := clGray;
  lblStatus.Caption := Format('Importando o pedido %d...', [CodPedido]);
  lblTentativa.Caption := '';
  memResultado.Clear;
  lblOrientacao.Caption := '';
  lblStatus.Repaint;                 // mostra a mensagem antes de aguardar o portal
  Screen.Cursor := crHourGlass;
  try
    try
      Res := ServicoImportacao(qryRecentes.Connection as TFDConnection)
        .Importar(CodPedido);
    except
      on E: Exception do
      begin
        lblStatus.Caption := '';
        ShowMessage('Não foi possível importar: ' + E.Message);
        Exit;
      end;
    end;
  finally
    Screen.Cursor := crDefault;
    btnImportar.Enabled := True;
  end;

  MostrarResultado(Res);
  CarregarRecentes;
end;

procedure TFrameImportar.CarregarRecentes;
var
  Fld: TField;
begin
  qryRecentes.Close;
  qryRecentes.SQL.Text :=
    'SELECT FIRST 10 ID, COD_PEDIDO_PORTAL, INICIO, STATUS ' +
    'FROM IMPORTACAO_TENTATIVA ORDER BY ID DESC';
  qryRecentes.Open;
  qryRecentes.FieldByName('ID').DisplayLabel := 'Nº';
  qryRecentes.FieldByName('COD_PEDIDO_PORTAL').DisplayLabel := 'Pedido';
  qryRecentes.FieldByName('INICIO').DisplayLabel := 'Início';
  qryRecentes.FieldByName('STATUS').DisplayLabel := 'Status';
  Fld := qryRecentes.FieldByName('INICIO');
  if Fld is TDateTimeField then
    TDateTimeField(Fld).DisplayFormat := 'dd/mm/yyyy hh:nn:ss';
end;

procedure TFrameImportar.MostrarResultado(const ARes: TResultadoImportacao);
begin
  lblStatus.Caption := TextoStatus(ARes.Status);

  if ARes.Sucesso then
    lblStatus.Font.Color := clGreen
  else if ARes.Status = STATUS_JA_IMPORTADO then
    lblStatus.Font.Color := clNavy
  else
    lblStatus.Font.Color := clMaroon;

  lblTentativa.Caption := Format('Tentativa nº %d', [ARes.TentativaId]);
  memResultado.Text := ARes.Mensagem;
  lblOrientacao.Caption := Orientacao(ARes.Status);
end;

function TFrameImportar.Orientacao(const AStatus: string): string;
begin
  if AStatus = STATUS_REJEITADO_CADASTRO then
    Result := 'Cadastre o cliente na tela Clientes (os produtos são mantidos ' +
      'no ERP) e use "Tentar novamente" no Histórico.'
  else if AStatus = STATUS_ESTOQUE_INSUFICIENTE then
    Result := 'Ajuste o estoque na tela Estoque e use "Tentar novamente" ' +
      'no Histórico.'
  else if AStatus = STATUS_FALHA_AUTENTICACAO then
    Result := 'Confira usuário e senha no config.ini e reinicie o programa.'
  else if AStatus = STATUS_FALHA_API then
    Result := 'Verifique a conexão e use "Tentar novamente" no Histórico.'
  else if AStatus = STATUS_FALHA_GRAVACAO then
    Result := 'Use "Tentar novamente" no Histórico; se repetir, avise o suporte.'
  else
    Result := '';
end;

function TFrameImportar.TextoStatus(const AStatus: string): string;
begin
  if AStatus = STATUS_IMPORTADO then
    Result := 'Pedido importado com sucesso'
  else if AStatus = STATUS_JA_IMPORTADO then
    Result := 'Pedido já importado'
  else if AStatus = STATUS_NAO_ENCONTRADO then
    Result := 'Pedido não encontrado no portal'
  else if AStatus = STATUS_FALHA_AUTENTICACAO then
    Result := 'Falha de autenticação no portal'
  else if AStatus = STATUS_FALHA_API then
    Result := 'Falha na comunicação com o portal'
  else if AStatus = STATUS_REJEITADO_CADASTRO then
    Result := 'Pedido rejeitado: cadastro pendente'
  else if AStatus = STATUS_ESTOQUE_INSUFICIENTE then
    Result := 'Pedido rejeitado: estoque insuficiente'
  else if AStatus = STATUS_FALHA_GRAVACAO then
    Result := 'Falha ao gravar o pedido'
  else
    Result := AStatus;
end;

end.
