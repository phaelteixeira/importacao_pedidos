unit uFrameClientes;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, FireDAC.Stan.Intf,
  FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error, FireDAC.DatS,
  FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  Data.DB, Vcl.Grids, Vcl.DBGrids, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client;

type
  TFrameClientes = class(TFrame)
    qryClientes: TFDQuery;
    dsClientes: TDataSource;
    pgClientes: TPageControl;
    tabLista: TTabSheet;
    tabForm: TTabSheet;
    pnlTopo: TPanel;
    edtBusca: TEdit;
    btnNovo: TButton;
    btnEditar: TButton;
    gridClientes: TDBGrid;
    lblID: TLabel;
    edtID: TEdit;
    lblNome: TLabel;
    edtNome: TEdit;
    edtCodPortal: TEdit;
    lblCodPortal: TLabel;
    btnSalvar: TButton;
    btnCancelar: TButton;
    lblAvisoCodigo: TLabel;
    tmrBusca: TTimer;
    procedure btnNovoClick(Sender: TObject);
    procedure btnEditarClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure btnSalvarClick(Sender: TObject);
    procedure edtBuscaChange(Sender: TObject);
    procedure gridClientesDblClick(Sender: TObject);
    procedure tmrBuscaTimer(Sender: TObject);
  private
    { Private declarations }
    FModoEdicao: Boolean; // False = Cadastrando , True = Editando
    FIdEmEdicao: Integer; // ID do cliente que está sendo editado
    FVeioDoHistorico: Boolean;   // cadastro aberto a partir de uma rejeição
    FCodigoOriginal: Integer;    // código do portal do cliente em edição, antes de qualquer troca
    procedure CarregarLista;
    procedure MostrarLista;
    procedure MostrarFormulario;
    procedure LimparFormulario;
    function ClienteTemPedidos(AClienteId: Integer): Boolean;
  public
    { Public declarations }
    procedure Iniciar;
    procedure NovoComCodigoPortal(ACodPortal: Integer);
  end;

implementation

{$R *.dfm}

uses DM_Con;

{ TFrameClientes }

procedure TFrameClientes.btnCancelarClick(Sender: TObject);
begin
  FVeioDoHistorico := False;
  LimparFormulario;
  MostrarLista;
end;

procedure TFrameClientes.btnEditarClick(Sender: TObject);
begin
  if qryClientes.IsEmpty then
  begin
    ShowMessage('Selecione um cliente na lista.');
    Exit;
  end;
  FModoEdicao := True;
  FIdEmEdicao := qryClientes.FieldByName('ID').AsInteger;
  edtID.Text := IntToStr(FIdEmEdicao);
  edtID.ReadOnly := True;
  edtCodPortal.Text := qryClientes.FieldByName('COD_PORTAL').AsString;
  edtNome.Text := qryClientes.FieldByName('NOME').AsString;
  FCodigoOriginal := qryClientes.FieldByName('COD_PORTAL').AsInteger;
  if ClienteTemPedidos(FIdEmEdicao) then
  begin
    edtCodPortal.ReadOnly := True;
    lblAvisoCodigo.Caption := 'O código do portal não pode ser alterado: ' +
      'este cliente já possui pedidos importados.';
  end
  else
  begin
    edtCodPortal.ReadOnly := False;
    lblAvisoCodigo.Caption := '';
  end;
  MostrarFormulario;
  if edtNome.CanFocus then
    edtNome.SetFocus;
end;

procedure TFrameClientes.btnNovoClick(Sender: TObject);
begin
  FModoEdicao := False;
  FIdEmEdicao := 0;
  FVeioDoHistorico := False;
  LimparFormulario;
  MostrarFormulario;
  if edtNome.CanFocus then
    edtNome.SetFocus;
end;

procedure TFrameClientes.btnSalvarClick(Sender: TObject);
var
  Qry: TFDQuery;
  LId: Integer;        // ID digitado, já convertido para número
  LCod: Integer;       // Código Portal digitado, já convertido para número
  LIdSalvo: Integer;   // ID do cliente que será gravado
begin

  if not TryStrToInt(Trim(edtID.Text), LId) or (LId <= 0) then
  begin
    ShowMessage('ID inválido. Informe apenas números maiores que zero.');
    if edtID.CanFocus then
      edtID.SetFocus;
    Exit;
  end;

  if Trim(edtNome.Text) = '' then
  begin
    ShowMessage('Informe o nome do cliente.');
    if edtNome.CanFocus then
      edtNome.SetFocus;
    Exit;
  end;

  if not TryStrToInt(Trim(edtCodPortal.Text), LCod) or (LCod <= 0) then
  begin
    ShowMessage('Código Portal inválido. Informe apenas números maiores que zero.');
    if edtCodPortal.CanFocus then
      edtCodPortal.SetFocus;
    Exit;
  end;

  // Não troca código de cliente que já tem pedido
  if FModoEdicao and (LCod <> FCodigoOriginal)
     and ClienteTemPedidos(FIdEmEdicao) then
  begin
    ShowMessage('O código do portal não pode ser alterado: este cliente já ' +
      'possui pedidos importados.');
    edtCodPortal.Text := FCodigoOriginal.ToString;
    Exit;
  end;

  Qry := TFDQuery.Create(nil);
  try
    Qry.Connection := qryClientes.Connection;

    // verifica código portal
    Qry.SQL.Text :=
      'SELECT ID, NOME FROM CLIENTE WHERE COD_PORTAL = :COD AND ID <> :ID';
    Qry.ParamByName('COD').AsInteger := LCod;
    Qry.ParamByName('ID').AsInteger := FIdEmEdicao;
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      ShowMessage(Format('O Código Portal %d já está em uso pelo cliente ' +
        '"%s" (ID %d). O cadastro existente foi preservado.',
        [LCod, Qry.FieldByName('NOME').AsString,
         Qry.FieldByName('ID').AsInteger]));
      Exit;
    end;
    Qry.Close;

    // Cadastro novo
    if not FModoEdicao then
    begin
      Qry.SQL.Text := 'SELECT NOME FROM CLIENTE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := LId;
      Qry.Open;
      if not Qry.IsEmpty then
      begin
        ShowMessage(Format('O ID %d já está em uso pelo cliente "%s".',
          [LId, Qry.FieldByName('NOME').AsString]));
        if edtID.CanFocus then
          edtID.SetFocus;
        Exit;
      end;
      Qry.Close;
    end;

    // Gravar
    if FModoEdicao then
    begin
      Qry.SQL.Text :=
        'UPDATE CLIENTE SET COD_PORTAL = :COD, NOME = :NOME WHERE ID = :ID';
      LIdSalvo := FIdEmEdicao;
    end
    else
    begin
      Qry.SQL.Text :=
        'INSERT INTO CLIENTE (ID, COD_PORTAL, NOME) VALUES (:ID, :COD, :NOME)';
      LIdSalvo := LId;
    end;

    Qry.ParamByName('ID').AsInteger := LIdSalvo;
    Qry.ParamByName('COD').AsInteger := LCod;
    Qry.ParamByName('NOME').AsString := Trim(edtNome.Text);

    try
      Qry.ExecSQL;
    except
      on E: EFDDBEngineException do
      begin
        if E.Kind = ekUKViolated then
          ShowMessage('Já existe um cliente com este ID ou Código Portal. ' +
            'Outra pessoa pode ter acabado de cadastrá-lo. Confira a lista ' +
            'e tente de novo.')
        else
          ShowMessage('Não foi possível salvar o cliente.' + sLineBreak +
            'Detalhe: ' + E.Message);
        Exit;
      end;
      on E: Exception do
      begin
        ShowMessage('Não foi possível salvar o cliente.' + sLineBreak +
          'Detalhe: ' + E.Message);
        Exit;
      end;
    end;

    if FModoEdicao and (Qry.RowsAffected = 0) then
    begin
      ShowMessage('O cliente não foi encontrado. Ele pode ter sido excluído ' +
        'por outro usuário.');
      Exit;
    end;
  finally
    Qry.Free;
  end;

  // Atualiza a tela
  CarregarLista;
  qryClientes.Locate('ID', LIdSalvo, []);
  LimparFormulario;
  MostrarLista;

  if FVeioDoHistorico then
  begin
    FVeioDoHistorico := False;
    ShowMessage('Cliente cadastrado. Para reprocessar o pedido, abra o ' +
      'Histórico de Importações, selecione a rejeição e use "Tentar novamente".');
  end;
end;

procedure TFrameClientes.CarregarLista;
begin
  qryClientes.Close;
  qryClientes.SQL.Text := 'SELECT ID, COD_PORTAL, NOME FROM CLIENTE';

  if Trim(edtBusca.Text) <> '' then
    qryClientes.SQL.Add('WHERE CAST(ID AS VARCHAR(20)) CONTAINING :BUSCA ' +
                        'OR NOME CONTAINING :BUSCA ' +
                        'OR CAST(COD_PORTAL AS VARCHAR(20)) CONTAINING :BUSCA');

  qryClientes.SQL.Add('ORDER BY COD_PORTAL');

  if Trim(edtBusca.Text) <> '' then
    qryClientes.ParamByName('BUSCA').AsString := Trim(edtBusca.Text);

  qryClientes.Open;
end;

function TFrameClientes.ClienteTemPedidos(AClienteId: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := TFDQuery.Create(nil);
  try
    Qry.Connection := qryClientes.Connection;
    Qry.SQL.Text := 'SELECT FIRST 1 1 FROM PEDIDO WHERE CLIENTE_ID = :ID';
    Qry.ParamByName('ID').AsInteger := AClienteId;
    Qry.Open;
    Result := not Qry.IsEmpty;
  finally
    Qry.Free;
  end;
end;

procedure TFrameClientes.edtBuscaChange(Sender: TObject);
begin
  tmrBusca.Enabled := False;
  tmrBusca.Enabled := True;
end;

procedure TFrameClientes.gridClientesDblClick(Sender: TObject);
begin
  btnEditarClick(Self);
end;

procedure TFrameClientes.Iniciar;
begin
  tabLista.TabVisible := False;
  tabForm.TabVisible := False;
  FVeioDoHistorico := False;
  CarregarLista;
  MostrarLista;
end;

procedure TFrameClientes.LimparFormulario;
begin
  edtID.Clear;
  edtID.ReadOnly := False;
  edtCodPortal.Clear;
  edtNome.Clear;
  edtCodPortal.ReadOnly := False;
  lblAvisoCodigo.Caption := '';
  FCodigoOriginal := 0;
end;

procedure TFrameClientes.MostrarFormulario;
begin
  pgClientes.ActivePage := tabForm;
end;

procedure TFrameClientes.MostrarLista;
begin
  pgClientes.ActivePage := tabLista;
end;

procedure TFrameClientes.NovoComCodigoPortal(ACodPortal: Integer);
begin
  FModoEdicao := False;
  FIdEmEdicao := 0;
  FVeioDoHistorico := True;
  LimparFormulario;
  edtCodPortal.Text := ACodPortal.ToString;
  MostrarFormulario;
  if edtNome.CanFocus then
    edtNome.SetFocus;
end;

procedure TFrameClientes.tmrBuscaTimer(Sender: TObject);
begin
  tmrBusca.Enabled := False;
  CarregarLista;
end;

end.
