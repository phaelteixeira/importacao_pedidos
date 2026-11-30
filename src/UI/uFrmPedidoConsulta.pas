unit uFrmPedidoConsulta;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, FireDAC.Stan.Intf, FireDAC.Stan.Option,
  FireDAC.Stan.Param, FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf,
  FireDAC.DApt.Intf, FireDAC.Stan.Async, FireDAC.DApt, Data.DB, Vcl.Grids,
  Vcl.DBGrids, Vcl.StdCtrls, Vcl.ExtCtrls, FireDAC.Comp.DataSet,
  FireDAC.Comp.Client;

type
  TFrmPedidoConsulta = class(TForm)
    qryCab: TFDQuery;
    qryItens: TFDQuery;
    dsItens: TDataSource;
    pnlCabecalho: TPanel;
    lblPedido: TLabel;
    lblCliente: TLabel;
    lblData: TLabel;
    pnlRodape: TPanel;
    lblTotal: TLabel;
    btnFechar: TButton;
    gridItens: TDBGrid;
  private
    { Private declarations }
    function Carregar(AConexao: TFDConnection; ACodPedido: Integer): Boolean;
  public
    { Public declarations }
    class procedure Exibir(AConexao: TFDConnection; ACodPedido: Integer);
  end;

var
  FrmPedidoConsulta: TFrmPedidoConsulta;

implementation

{$R *.dfm}

{ TFrmPedidoContulta }

function TFrmPedidoConsulta.Carregar(AConexao: TFDConnection;
  ACodPedido: Integer): Boolean;
var
  PedidoId: Integer;
  Fld: TField;
begin
  Result := False;
  qryCab.Connection := AConexao;
  qryItens.Connection := AConexao;

  // Cabeçalho: pedido + cliente
  qryCab.Close;
  qryCab.SQL.Text :=
    'SELECT P.ID, P.COD_PORTAL, P.DATA_IMPORTACAO, P.TOTAL_LIQUIDO, ' +
    '  C.ID AS CLIENTE_ID, C.COD_PORTAL AS CLIENTE_COD_PORTAL, C.NOME ' +
    'FROM PEDIDO P ' +
    'JOIN CLIENTE C ON C.ID = P.CLIENTE_ID ' +
    'WHERE P.COD_PORTAL = :COD';
  qryCab.ParamByName('COD').AsInteger := ACodPedido;
  qryCab.Open;
  if qryCab.IsEmpty then
    Exit;

  PedidoId := qryCab.FieldByName('ID').AsInteger;
  lblPedido.Caption := Format('Pedido (número externo): %d', [ACodPedido]);
  lblCliente.Caption := Format('Cliente: %s  (ID interno %d, Código Portal %d)',
    [qryCab.FieldByName('NOME').AsString,
     qryCab.FieldByName('CLIENTE_ID').AsInteger,
     qryCab.FieldByName('CLIENTE_COD_PORTAL').AsInteger]);
  lblData.Caption := 'Importado em: ' + FormatDateTime('dd/mm/yyyy hh:nn:ss',
    qryCab.FieldByName('DATA_IMPORTACAO').AsDateTime);
  lblTotal.Caption := 'Total líquido do pedido: ' +
    CurrToStrF(qryCab.FieldByName('TOTAL_LIQUIDO').AsCurrency, ffNumber, 2);

  // Itens: produto, quantidade, preço unitário e valor líquido
  qryItens.Close;
  qryItens.SQL.Text :=
    'SELECT I.SEQUENCIA, PR.ID AS PRODUTO_ID, PR.COD_PORTAL, PR.DESCRICAO, ' +
    '  I.QUANTIDADE, I.PRECO_UNITARIO, I.TOTAL_LIQUIDO ' +
    'FROM PEDIDO_ITEM I ' +
    'JOIN PRODUTO PR ON PR.ID = I.PRODUTO_ID ' +
    'WHERE I.PEDIDO_ID = :PEDIDO ' +
    'ORDER BY I.SEQUENCIA';
  qryItens.ParamByName('PEDIDO').AsInteger := PedidoId;
  qryItens.Open;

  // Títulos e formatos das colunas
  qryItens.FieldByName('SEQUENCIA').DisplayLabel := 'Item';
  qryItens.FieldByName('PRODUTO_ID').DisplayLabel := 'Cód. interno';
  qryItens.FieldByName('COD_PORTAL').DisplayLabel := 'Código Portal';
  qryItens.FieldByName('DESCRICAO').DisplayLabel := 'Produto';
  qryItens.FieldByName('QUANTIDADE').DisplayLabel := 'Quantidade';
  qryItens.FieldByName('PRECO_UNITARIO').DisplayLabel := 'Preço unitário';
  qryItens.FieldByName('TOTAL_LIQUIDO').DisplayLabel := 'Valor líquido';
  Fld := qryItens.FieldByName('PRECO_UNITARIO');
  if Fld is TNumericField then
    TNumericField(Fld).DisplayFormat := '#,##0.00';
  Fld := qryItens.FieldByName('TOTAL_LIQUIDO');
  if Fld is TNumericField then
    TNumericField(Fld).DisplayFormat := '#,##0.00';

  Result := True;
end;

class procedure TFrmPedidoConsulta.Exibir(AConexao: TFDConnection;
  ACodPedido: Integer);
var
  Janela: TFrmPedidoConsulta;
begin
  Janela := TFrmPedidoConsulta.Create(Application);
  try
    if Janela.Carregar(AConexao, ACodPedido) then
      Janela.ShowModal
    else
      ShowMessage(Format('O pedido %d não foi encontrado na base ' +
        '(ainda não foi importado).', [ACodPedido]));
  finally
    Janela.Free;
  end;
end;

end.
