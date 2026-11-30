unit PedidosB2B;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ComCtrls, Vcl.ExtCtrls,
  Vcl.StdCtrls, Vcl.Buttons, uFrameClientes;

type
  TClasseFrame = class of TFrame;

  TMain_Screen = class(TForm)
    pnlMenu: TPanel;
    pnlConteudo: TPanel;
    pnlTopo: TPanel;
    barStatus: TStatusBar;
    btnMenuClientes: TBitBtn;
    btnMenuEstoque: TBitBtn;
    btnMenuImportar: TBitBtn;
    btnMenuHistorico: TBitBtn;
    btnMenuSair: TBitBtn;
    procedure FormShow(Sender: TObject);
    procedure btnMenuClientesClick(Sender: TObject);
    procedure btnMenuEstoqueClick(Sender: TObject);
    procedure btnMenuHistoricoClick(Sender: TObject);
    procedure btnMenuImportarClick(Sender: TObject);
    procedure btnMenuSairClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  private
    { Private declarations }
    FFrameAtual: TFrame;
    procedure MostrarTela(AClasse: TClasseFrame);
    procedure AbrirCadastroCliente(ACodPortal: Integer);
  public
    { Public declarations }
  end;
var
  Main_Screen: TMain_Screen;

implementation

{$R *.dfm}

uses System.IniFiles, uPortalClient, uCarrinho, uImportacaoRepository, DM_Con,
  uImportacaoService, uFrameEstoque, uFrameHistorico, uFrameImportar;

procedure TMain_Screen.AbrirCadastroCliente(ACodPortal: Integer);
begin
  // Adia a troca de tela: o frame do Histórico ainda está executando o clique
  // do botão e não pode ser destruído agora.
  TThread.ForceQueue(nil,
  procedure
  begin
    MostrarTela(TFrameClientes);
    TFrameClientes(FFrameAtual).Iniciar;
    TFrameClientes(FFrameAtual).NovoComCodigoPortal(ACodPortal);
  end);
end;

procedure TMain_Screen.btnMenuClientesClick(Sender: TObject);
begin
  MostrarTela(TFrameClientes);
  TFrameClientes(FFrameAtual).Iniciar;
end;

procedure TMain_Screen.btnMenuEstoqueClick(Sender: TObject);
begin
  MostrarTela(TFrameEstoque);
  TFrameEstoque(FFrameAtual).Iniciar;
end;

procedure TMain_Screen.btnMenuHistoricoClick(Sender: TObject);
begin
  MostrarTela(TFrameHistorico);
  TFrameHistorico(FFrameAtual).OnCadastrarCliente := AbrirCadastroCliente;
  TFrameHistorico(FFRameAtual).Iniciar;
end;

procedure TMain_Screen.btnMenuImportarClick(Sender: TObject);
begin
  MostrarTela(TFrameImportar);
  TFrameImportar(FFrameAtual).Iniciar;
end;

procedure TMain_Screen.btnMenuSairClick(Sender: TObject);
begin
  Close;
end;

procedure TMain_Screen.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := MessageDlg('Deseja sair do sistema?', mtConfirmation, [mbYes, mbNo],0) = mrYes;
end;

procedure TMain_Screen.FormShow(Sender: TObject);
begin
  btnMenuClientesClick(nil);
end;

procedure TMain_Screen.MostrarTela(AClasse: TClasseFrame);
begin
  if Assigned(FFrameAtual) then
    FreeAndNil(FFrameAtual);
  FFrameAtual := AClasse.Create(Self);
  FFrameAtual.Parent := pnlConteudo;
  FFrameAtual.Align := alClient;
end;

end.
