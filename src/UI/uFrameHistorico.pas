unit uFrameHistorico;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, FireDAC.Stan.Intf,
  FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error, FireDAC.DatS,
  FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  Data.DB, Vcl.Grids, Vcl.DBGrids, Vcl.StdCtrls, Vcl.DBCtrls, Vcl.ExtCtrls,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client, uFrmPedidoConsulta;

type
  TCadastrarClienteEvent = procedure(ACodPortal: Integer) of object;

  TFrameHistorico = class(TFrame)
    qryHistorico: TFDQuery;
    dsHistorico: TDataSource;
    pnlTopo: TPanel;
    lblStatus: TLabel;
    cbStatus: TComboBox;
    lblPedido: TLabel;
    edtPedido: TEdit;
    btnAtualizar: TButton;
    btnRetentar: TButton;
    pnlDetalhe: TPanel;
    lblDetalhe: TLabel;
    lblDica: TLabel;
    memMensagem: TDBMemo;
    gridHistorico: TDBGrid;
    btnConsultar: TButton;
    btnCadastrarCliente: TButton;
    procedure qryHistoricoAfterScroll(DataSet: TDataSet);
    procedure cbStatusChange(Sender: TObject);
    procedure edtPedidoChange(Sender: TObject);
    procedure btnAtualizarClick(Sender: TObject);
    procedure btnRetentarClick(Sender: TObject);
    procedure btnConsultarClick(Sender: TObject);
    procedure btnCadastrarClienteClick(Sender: TObject);
  private
    { Private declarations }
    FOnCadastrarCliente: TCadastrarClienteEvent;
    procedure CarregarLista(AIdParaPosicionar: Integer = 0);
    function MotivoNaoRetentar: string;
    procedure AtualizarBotao;
  public
    { Public declarations }
    procedure Iniciar;
    property OnCadastrarCliente: TCadastrarClienteEvent
    read FOnCadastrarCliente write FOnCadastrarCliente;
  end;

implementation

{$R *.dfm}

uses DM_Con, uImportacaoService, uServicos;

{ TFrameHistorico }

procedure TFrameHistorico.Iniciar;
begin
  cbStatus.Items.Clear;
  cbStatus.Items.Add('(Todos)');
  cbStatus.Items.Add('EM_ANDAMENTO');
  cbStatus.Items.Add(STATUS_IMPORTADO);
  cbStatus.Items.Add(STATUS_JA_IMPORTADO);
  cbStatus.Items.Add(STATUS_NAO_ENCONTRADO);
  cbStatus.Items.Add(STATUS_FALHA_AUTENTICACAO);
  cbStatus.Items.Add(STATUS_FALHA_API);
  cbStatus.Items.Add(STATUS_REJEITADO_CADASTRO);
  cbStatus.Items.Add(STATUS_ESTOQUE_INSUFICIENTE);
  cbStatus.Items.Add(STATUS_FALHA_GRAVACAO);
  cbStatus.ItemIndex := 0;
  CarregarLista;
end;

procedure TFrameHistorico.AtualizarBotao;
var
  Status, Mensagem: string;
begin
  lblDica.Caption := MotivoNaoRetentar;
  btnRetentar.Enabled := lblDica.Caption = '';

  Status := '';
  Mensagem := '';
  if qryHistorico.Active and not qryHistorico.IsEmpty then
  begin
    Status := qryHistorico.FieldByName('STATUS').AsString;
    Mensagem := qryHistorico.FieldByName('MENSAGEM').AsString;
  end;

  // Consultar: só quando o pedido existe na base
  btnConsultar.Enabled := (Status = STATUS_IMPORTADO) or
    (Status = STATUS_JA_IMPORTADO);
  // Cadastrar cliente: só em rejeição por cliente ausente
  btnCadastrarCliente.Enabled := (Status = STATUS_REJEITADO_CADASTRO) and
    (ClienteAusenteDaMensagem(Mensagem) > 0);
end;

procedure TFrameHistorico.btnAtualizarClick(Sender: TObject);
var
  IdAtual: Integer;
begin
  IdAtual := 0;
  if qryHistorico.Active and not qryHistorico.IsEmpty then
    IdAtual := qryHistorico.FieldByName('ID').AsInteger;
  CarregarLista;
end;

procedure TFrameHistorico.btnCadastrarClienteClick(Sender: TObject);
var
  Cod: Integer;
begin
  Cod := ClienteAusenteDaMensagem(
    qryHistorico.FieldByName('MENSAGEM').AsString);
  if Cod <= 0 then
  begin
    ShowMessage('Não foi possível identificar o código do cliente ' +
      'nesta tentativa.');
    Exit;
  end;
  if Assigned(FOnCadastrarCliente) then
    FOnCadastrarCliente(Cod);   // o form principal abre a tela de Clientes
end;

procedure TFrameHistorico.btnConsultarClick(Sender: TObject);
begin
  if qryHistorico.IsEmpty then
    Exit;
  TFrmPedidoConsulta.Exibir(qryHistorico.Connection as TFDConnection,
    qryHistorico.FieldByName('COD_PEDIDO_PORTAL').AsInteger);
end;

procedure TFrameHistorico.btnRetentarClick(Sender: TObject);
var
  Motivo: string;
  CodPedido, OrigemId: Integer;
  Res: TResultadoImportacao;
begin
  Motivo := MotivoNaoRetentar;
  if Motivo <> '' then
  begin
    ShowMessage(Motivo);
    Exit;
  end;

  CodPedido := qryHistorico.FieldByName('COD_PEDIDO_PORTAL').AsInteger;
  OrigemId := qryHistorico.FieldByName('ID').AsInteger;

  if MessageDlg(Format('Tentar novamente a importação do pedido %d?',
       [CodPedido]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  Screen.Cursor := crHourGlass;   // a consulta ao portal pode demorar um pouco
  try
    Res := ServicoImportacao(qryHistorico.Connection as TFDConnection)
      .Importar(CodPedido, OrigemId);
  finally
    Screen.Cursor := crDefault;
  end;

  ShowMessage(Format('Nova tentativa nº %d' + sLineBreak + 'Status: %s' +
    sLineBreak + '%s', [Res.TentativaId, Res.Status, Res.Mensagem]));
  CarregarLista(Res.TentativaId);   // mostra a nova tentativa na lista
end;

procedure TFrameHistorico.CarregarLista(AIdParaPosicionar: Integer);
var
  Fld: TField;
begin
  qryHistorico.Close;
  // EH_ULTIMA = 1 quando a tentativa é a mais recente do seu pedido
  qryHistorico.SQL.Text :=
    'SELECT T.ID, T.COD_PEDIDO_PORTAL, T.INICIO, T.FIM, T.STATUS, ' +
    '  T.MENSAGEM, T.TENTATIVA_ORIGEM_ID, ' +
    '  CASE WHEN T.ID = (SELECT MAX(T2.ID) FROM IMPORTACAO_TENTATIVA T2 ' +
    '    WHERE T2.COD_PEDIDO_PORTAL = T.COD_PEDIDO_PORTAL) ' +
    '  THEN 1 ELSE 0 END AS EH_ULTIMA ' +
    'FROM IMPORTACAO_TENTATIVA T ' +
    'WHERE 1 = 1';
  if cbStatus.ItemIndex > 0 then
    qryHistorico.SQL.Add('AND T.STATUS = :STATUS');
  if Trim(edtPedido.Text) <> '' then
    qryHistorico.SQL.Add('AND T.COD_PEDIDO_PORTAL = :PEDIDO');
  qryHistorico.SQL.Add('ORDER BY T.ID DESC');

  if cbStatus.ItemIndex > 0 then
    qryHistorico.ParamByName('STATUS').AsString :=
      cbStatus.Items[cbStatus.ItemIndex];
  if Trim(edtPedido.Text) <> '' then
    qryHistorico.ParamByName('PEDIDO').AsInteger :=
      StrToIntDef(Trim(edtPedido.Text), 0);
  qryHistorico.Open;

  // Títulos e formatos das colunas
  qryHistorico.FieldByName('ID').DisplayLabel := 'Nº';
  qryHistorico.FieldByName('COD_PEDIDO_PORTAL').DisplayLabel := 'Pedido';
  qryHistorico.FieldByName('INICIO').DisplayLabel := 'Início';
  qryHistorico.FieldByName('FIM').DisplayLabel := 'Fim';
  qryHistorico.FieldByName('STATUS').DisplayLabel := 'Status';
  qryHistorico.FieldByName('TENTATIVA_ORIGEM_ID').DisplayLabel := 'Origem';
  qryHistorico.FieldByName('MENSAGEM').Visible := False;   // vai no painel
  qryHistorico.FieldByName('EH_ULTIMA').Visible := False;  // uso interno
  Fld := qryHistorico.FieldByName('INICIO');
  if Fld is TDateTimeField then
    TDateTimeField(Fld).DisplayFormat := 'dd/mm/yyyy hh:nn:ss';
  Fld := qryHistorico.FieldByName('FIM');
  if Fld is TDateTimeField then
    TDateTimeField(Fld).DisplayFormat := 'dd/mm/yyyy hh:nn:ss';

  if AIdParaPosicionar > 0 then
    qryHistorico.Locate('ID', AIdParaPosicionar, []);
  AtualizarBotao;
end;

procedure TFrameHistorico.cbStatusChange(Sender: TObject);
begin
  CarregarLista;
end;

procedure TFrameHistorico.edtPedidoChange(Sender: TObject);
begin
  CarregarLista;
end;

function TFrameHistorico.MotivoNaoRetentar: string;
var
  Status: string;
begin
  Result := '';
  if (not qryHistorico.Active) or qryHistorico.IsEmpty then
  begin
    Result := 'Selecione uma tentativa.';
    Exit;
  end;
  Status := qryHistorico.FieldByName('STATUS').AsString;
  if Status = STATUS_IMPORTADO then
    Result := 'Esta tentativa já importou o pedido com sucesso.'
  else if Status = STATUS_JA_IMPORTADO then
    Result := 'O pedido já estava importado; não há o que tentar de novo.'
  else if Status = 'EM_ANDAMENTO' then
    Result := 'Esta tentativa ainda não foi encerrada.';
end;

procedure TFrameHistorico.qryHistoricoAfterScroll(DataSet: TDataSet);
begin
  AtualizarBotao;
end;

end.
