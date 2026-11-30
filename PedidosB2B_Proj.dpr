program PedidosB2B_Proj;

uses
  Vcl.Forms,
  PedidosB2B in 'PedidosB2B.pas' {Main_Screen},
  DM_Con in 'src\Data\DM_Con.pas' {DataModule2: TDataModule},
  Vcl.Themes,
  Vcl.Styles,
  uFrameClientes in 'src\UI\uFrameClientes.pas' {FrameClientes: TFrame},
  uPortalClient in 'src\Services\uPortalClient.pas',
  uCarrinho in 'src\Model\uCarrinho.pas',
  uImportacaoRepository in 'src\Data\uImportacaoRepository.pas',
  uImportacaoService in 'src\Services\uImportacaoService.pas',
  uEstoqueRepository in 'src\Data\uEstoqueRepository.pas',
  uFrameEstoque in 'src\UI\uFrameEstoque.pas' {FrameEstoque: TFrame},
  uServicos in 'src\Core\uServicos.pas',
  uFrameHistorico in 'src\UI\uFrameHistorico.pas' {FrameHistorico: TFrame},
  uFrameImportar in 'src\UI\uFrameImportar.pas' {FrameImportar: TFrame},
  uFrmPedidoConsulta in 'src\UI\uFrmPedidoConsulta.pas' {FrmPedidoConsulta};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  TStyleManager.TrySetStyle('Cyan Dusk');
  Application.CreateForm(TMain_Screen, Main_Screen);
  Application.CreateForm(TDataModule2, DataModule2);
  Application.Run;
end.
