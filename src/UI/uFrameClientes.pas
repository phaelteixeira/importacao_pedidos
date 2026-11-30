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
    procedure btnNovoClick(Sender: TObject);
    procedure btnEditarClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure btnSalvarClick(Sender: TObject);
    procedure edtBuscaChange(Sender: TObject);
    procedure gridClientesDblClick(Sender: TObject);
  private
    { Private declarations }
    FModoEdicao: Boolean; // False = Cadastrando , True = Editando
    FIdEmEdicao: Integer; // ID do cliente que está sendo editado
    FVeioDoHistorico: Boolean;   // cadastro aberto a partir de uma rejeição
    procedure CarregarLista;
    procedure MostrarLista;
    procedure MostrarFormulario;
    procedure LimparFormulario;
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
  MostrarLista;
  edtId.Text := '';
  edtCodPortal.Text := '';
  edtNome.Text := '';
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
  edtCodPortal.Text := qryClientes.FieldByName('COD_PORTAL').AsString;
  edtNome.Text := qryClientes.FieldByName('NOME').AsString;
  MostrarFormulario;
  edtNome.SetFocus;
end;

procedure TFrameClientes.btnNovoClick(Sender: TObject);
begin
  FModoEdicao := False;
  FIdEmEdicao := 0;
  FVeioDoHistorico := False;
  LimparFormulario;
  MostrarFormulario;
  edtID.SetFocus;
end;

procedure TFrameClientes.btnSalvarClick(Sender: TObject);
var
  Qry: TFDQuery;
begin

  // Validar o que foi digitado
  if Trim(edtCodPortal.Text) = '' then
  begin
    ShowMessage('Informe o Código Portal.');
    edtCodPortal.SetFocus;
    Exit;
  end;

  if Trim(edtID.Text) = '' then
  begin
    ShowMessage('Informe o ID.');
    edtID.SetFocus;
    Exit;
  end;

  if Trim(edtNome.Text) = '' then
  begin
    ShowMessage('Informe o nome do cliente.');
    edtNome.SetFocus;
    Exit;
  end;

  Qry := TFDQuery.Create(nil);

  try
    Qry.Connection := qryClientes.Connection;

    //Conferir se o código portal e ID já existe.
    Qry.SQL.Text :=
      'SELECT ID, NOME FROM CLIENTE WHERE COD_PORTAL = :COD AND ID <> :ID';
    Qry.ParamByName('COD').AsInteger := StrToInt(edtCodPortal.Text);
    Qry.ParamByName('ID').AsInteger := FIdEmEdicao;
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      ShowMessage(Format('O Código Portal %d já está em uso pelo cliente ' +
        '"%s" (ID %d). O cadastro existente foi preservado.',
        [StrToInt(edtCodPortal.Text), Qry.FieldByName('NOME').AsString,
         Qry.FieldByName('ID').AsInteger]));
      Exit;
    end;
    Qry.Close;

    // Gravar update se estiver editando, insert se for novo
    if FModoEdicao then
    begin
      Qry.SQL.Text := 'UPDATE CLIENTE SET COD_PORTAL = :COD, NOME = :NOME WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := FIdEmEdicao;
    end
    else
      Qry.SQL.Text := 'INSERT INTO CLIENTE (ID, COD_PORTAL, NOME) VALUES (:ID, :COD, :NOME)';

    Qry.ParamByName('ID').AsInteger := StrToInt(edtID.Text);
    Qry.ParamByName('COD').AsInteger := StrToInt(edtCodPortal.Text);
    Qry.ParamByName('Nome').AsString := Trim(edtNome.Text);
    Qry.ExecSQL;
  finally
    Qry.Free;
  end;

  CarregarLista;
  qryClientes.Locate('COD_PORTAL', edtCodPortal.Text, []);  // mostra o cliente salvo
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
    qryClientes.SQL.Add('WHERE NOME CONTAINING :BUSCA ' +
                        ' OR CAST(COD_PORTAL AS VARCHAR(20)) CONTAINING :BUSCA');

  qryClientes.SQL.Add('ORDER BY COD_PORTAL');

  if Trim(edtBusca.Text) <> '' then
    qryClientes.ParamByName('BUSCA').AsString := Trim(edtBusca.Text);

  qryClientes.Open;
end;

procedure TFrameClientes.edtBuscaChange(Sender: TObject);
begin
  CarregarLista;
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
  edtCodPortal.Clear;
  edtNome.Clear;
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

end.
