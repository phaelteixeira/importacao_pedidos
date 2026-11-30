unit uFrameEstoque;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, FireDAC.Stan.Intf,
  FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error, FireDAC.DatS,
  FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt,
  Data.DB, FireDAC.Comp.DataSet, FireDAC.Comp.Client, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, Vcl.DBGrids, Vcl.ComCtrls;

type
  TFrameEstoque = class(TFrame)
    qryEstoque: TFDQuery;
    dsEstoque: TDataSource;
    pgEstoque: TPageControl;
    tabLista: TTabSheet;
    tabAjuste: TTabSheet;
    pnlTopo: TPanel;
    edtBusca: TEdit;
    btnAjustar: TButton;
    gridEstoque: TDBGrid;
    lblProduto: TLabel;
    lblSaldo: TLabel;
    tgTipo: TRadioGroup;
    lblQuantidade: TLabel;
    edtQuantidade: TEdit;
    lblMotivo: TLabel;
    edtMotivo: TEdit;
    btnConfirmar: TButton;
    btnCancelar: TButton;
    tabMovimentos: TTabSheet;
    qryMov: TFDQuery;
    dsMov: TDataSource;
    pnlTopoMov: TPanel;
    lblFiltroMov: TLabel;
    btnTodosMov: TButton;
    btnVoltarMov: TButton;
    gridMov: TDBGrid;
    btnMovimentos: TButton;
    procedure edtBuscaChange(Sender: TObject);
    procedure btnAjustarClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure btnConfirmarClick(Sender: TObject);
    procedure gridEstoqueDblClick(Sender: TObject);
    procedure btnMovimentosClick(Sender: TObject);
    procedure btnTodosMovClick(Sender: TObject);
    procedure btnVoltarMovClick(Sender: TObject);
  private
    { Private declarations }
    FProdutoId: Integer;     // produto que está sendo ajustado
    FMovProdutoId: Integer;  // 0 = movimentos de todos os produtos
    FMovTitulo: string;      // texto do filtro mostrado na aba
    procedure CarregarLista(AIdParaPosicionar: Integer = 0);
    procedure MostrarLista;
    procedure MostrarAjuste;
    procedure CarregarMovimentos;
    procedure MostrarMovimentos;
  public
    { Public declarations }
    procedure Iniciar;
  end;

implementation

{$R *.dfm}

uses DM_Con, uEstoqueRepository;

{ TFrameEstoque }

procedure TFrameEstoque.edtBuscaChange(Sender: TObject);
begin
  CarregarLista;
end;

procedure TFrameEstoque.gridEstoqueDblClick(Sender: TObject);
begin
  btnAjustarClick(Self);
end;

procedure TFrameEstoque.Iniciar;
begin
  tabLista.TabVisible := False;
  tabAjuste.TabVisible := False;
  tabMovimentos.TabVisible := False;
  FProdutoId := 0;
  CarregarLista;
  MostrarLista;
end;

procedure TFrameEstoque.MostrarAjuste;
begin
  pgEstoque.ActivePage := tabAjuste;
end;

procedure TFrameEstoque.MostrarLista;
begin
  pgEstoque.ActivePage := tabLista;
end;

procedure TFrameEstoque.MostrarMovimentos;
begin
  pgEstoque.ActivePage := tabMovimentos;
end;

procedure TFrameEstoque.btnAjustarClick(Sender: TObject);
begin
  if qryEstoque.IsEmpty then
  begin
    ShowMessage('Selecione um produto na lista.');
    Exit;
  end;
  FProdutoId := qryEstoque.FieldByName('ID').AsInteger;
  lblProduto.Caption := Format('%s (Código Portal %d)',
    [qryEstoque.FieldByName('DESCRICAO').AsString,
     qryEstoque.FieldByName('COD_PORTAL').AsInteger]);
  lblSaldo.Caption := Format('Físico: %d    Reservado: %d    Disponível: %d',
    [qryEstoque.FieldByName('QTD_FISICA').AsInteger,
     qryEstoque.FieldByName('QTD_RESERVADA').AsInteger,
     qryEstoque.FieldByName('DISPONIVEL').AsInteger]);
  tgTipo.ItemIndex := 0;
  edtQuantidade.Clear;
  edtMotivo.Clear;
  MostrarAjuste;
  edtQuantidade.SetFocus;
end;

procedure TFrameEstoque.btnCancelarClick(Sender: TObject);
begin
  MostrarLista;
end;

procedure TFrameEstoque.btnConfirmarClick(Sender: TObject);
var
  Repo: TEstoqueRepository;
  Quantidade: Integer;
  Entrada: Boolean;
  Descricao, Mensagem: string;
begin
  if FProdutoId = 0 then
  begin
    ShowMessage('Selecione um produto na lista e use "Ajustar estoque".');
    MostrarLista;
    Exit;
  end;

  if not TryStrToInt(Trim(edtQuantidade.Text), Quantidade)
     or (Quantidade <= 0) then
  begin
    ShowMessage('Informe uma quantidade inteira maior que zero.');
    edtQuantidade.SetFocus;
    Exit;
  end;

  if Trim(edtMotivo.Text) = '' then
  begin
    ShowMessage('Informe o motivo do ajuste.');
    edtMotivo.SetFocus;
    Exit;
  end;

  Entrada := tgTipo.ItemIndex = 0;
  if Entrada then
    Descricao := 'entrada'
  else
    Descricao := 'saída';
  if MessageDlg(Format('Confirma %s de %d unidade(s)?', [Descricao, Quantidade]),
       mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  Repo := TEstoqueRepository.Create(qryEstoque.Connection as TFDConnection);
  try
    if Repo.AjustarFisico(FProdutoId, Entrada, Quantidade,
         edtMotivo.Text, Mensagem) then
    begin
      ShowMessage(Mensagem);
      CarregarLista(FProdutoId);   // atualiza e volta para o mesmo produto
      MostrarLista;
    end
    else
      ShowMessage(Mensagem);       // continua na aba para o usuário corrigir
  finally
    Repo.Free;
  end;
end;

procedure TFrameEstoque.btnMovimentosClick(Sender: TObject);
begin
  if qryEstoque.IsEmpty then
  begin
    FMovProdutoId := 0;
    FMovTitulo := '';
  end
  else
  begin
    FMovProdutoId := qryEstoque.FieldByName('ID').AsInteger;
    FMovTitulo := Format('%s (Cód. interno %d, Código Portal %d)',
      [qryEstoque.FieldByName('DESCRICAO').AsString,
       qryEstoque.FieldByName('ID').AsInteger,
       qryEstoque.FieldByName('COD_PORTAL').AsInteger]);
  end;
  CarregarMovimentos;
  MostrarMovimentos;
end;

procedure TFrameEstoque.btnTodosMovClick(Sender: TObject);
begin
  FMovProdutoId := 0;
  FMovTitulo := '';
  CarregarMovimentos;
end;

procedure TFrameEstoque.btnVoltarMovClick(Sender: TObject);
begin
  MostrarLista;
end;

procedure TFrameEstoque.CarregarLista(AIdParaPosicionar: Integer);
begin
  qryEstoque.Close;
  qryEstoque.SQL.Text :=
    'SELECT P.ID, P.COD_PORTAL, P.DESCRICAO, ' +
    '  COALESCE(E.QTD_FISICA, 0) AS QTD_FISICA, ' +
    '  COALESCE(E.QTD_RESERVADA, 0) AS QTD_RESERVADA, ' +
    '  COALESCE(E.QTD_FISICA, 0) - COALESCE(E.QTD_RESERVADA, 0) AS DISPONIVEL ' +
    'FROM PRODUTO P ' +
    'LEFT JOIN ESTOQUE E ON E.PRODUTO_ID = P.ID';
  if Trim(edtBusca.Text) <> '' then
    qryEstoque.SQL.Add(
      'WHERE CAST(P.ID AS VARCHAR(20)) CONTAINING :BUSCA ' +
      'OR CAST(P.COD_PORTAL AS VARCHAR(20)) CONTAINING :BUSCA ' +
      'OR P.DESCRICAO CONTAINING :BUSCA');
  qryEstoque.SQL.Add('ORDER BY P.DESCRICAO');
  if Trim(edtBusca.Text) <> '' then
    qryEstoque.ParamByName('BUSCA').AsString := Trim(edtBusca.Text);
  qryEstoque.Open;

  // Títulos mais amigáveis nas colunas do grid
  qryEstoque.FieldByName('COD_PORTAL').DisplayLabel := 'Código Portal';
  qryEstoque.FieldByName('DESCRICAO').DisplayLabel := 'Descrição';
  qryEstoque.FieldByName('QTD_FISICA').DisplayLabel := 'Físico';
  qryEstoque.FieldByName('QTD_RESERVADA').DisplayLabel := 'Reservado';
  qryEstoque.FieldByName('DISPONIVEL').DisplayLabel := 'Disponível';

  if AIdParaPosicionar > 0 then
    qryEstoque.Locate('ID', AIdParaPosicionar, []);
end;

procedure TFrameEstoque.CarregarMovimentos;
var
  Fld: TField;
begin
  qryMov.Close;
  qryMov.SQL.Text :=
    'SELECT M.ID, M.DATA_HORA, P.ID AS PRODUTO_ID, P.COD_PORTAL, ' +
    '  P.DESCRICAO, ' +
    '  CASE M.TIPO WHEN ''ENTRADA'' THEN ''Entrada'' ELSE ''Saída'' END AS TIPO, ' +
    '  M.QUANTIDADE, M.MOTIVO, M.FISICO_ANTERIOR, M.FISICO_POSTERIOR ' +
    'FROM MOVIMENTO_ESTOQUE M ' +
    'JOIN PRODUTO P ON P.ID = M.PRODUTO_ID ' +
    'WHERE 1 = 1';
  if FMovProdutoId > 0 then
    qryMov.SQL.Add('AND M.PRODUTO_ID = :PRODUTO');
  qryMov.SQL.Add('ORDER BY M.DATA_HORA DESC, M.ID DESC');
  if FMovProdutoId > 0 then
    qryMov.ParamByName('PRODUTO').AsInteger := FMovProdutoId;
  qryMov.Open;

  // Títulos e formatos das colunas
  qryMov.FieldByName('ID').Visible := False;
  qryMov.FieldByName('DATA_HORA').DisplayLabel := 'Data/hora';
  qryMov.FieldByName('PRODUTO_ID').DisplayLabel := 'Cód. interno';
  qryMov.FieldByName('COD_PORTAL').DisplayLabel := 'Código Portal';
  qryMov.FieldByName('DESCRICAO').DisplayLabel := 'Produto';
  qryMov.FieldByName('TIPO').DisplayLabel := 'Tipo';
  qryMov.FieldByName('QUANTIDADE').DisplayLabel := 'Quantidade';
  qryMov.FieldByName('MOTIVO').DisplayLabel := 'Motivo';
  qryMov.FieldByName('FISICO_ANTERIOR').DisplayLabel := 'Físico anterior';
  qryMov.FieldByName('FISICO_POSTERIOR').DisplayLabel := 'Físico posterior';
  Fld := qryMov.FieldByName('DATA_HORA');
  if Fld is TDateTimeField then
    TDateTimeField(Fld).DisplayFormat := 'dd/mm/yyyy hh:nn:ss';

  if FMovProdutoId > 0 then
    lblFiltroMov.Caption := 'Movimentos do produto: ' + FMovTitulo
  else
    lblFiltroMov.Caption := 'Movimentos de todos os produtos';
end;

end.
