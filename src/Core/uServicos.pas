unit uServicos;

interface

uses
  FireDAC.Comp.Client, uImportacaoService;

// Devolve o serviço de importação. É criado na primeira chamada e
// reaproveitado nas seguintes (assim o login no portal é feito uma vez só).
function ServicoImportacao(AConexao: TFDConnection): TImportacaoService;

implementation

uses
  System.SysUtils, System.IniFiles, uPortalClient, uImportacaoRepository;

var
  GPortal: TPortalClient;
  GRepo: TImportacaoRepository;
  GServico: TImportacaoService;

function ServicoImportacao(AConexao: TFDConnection): TImportacaoService;
var
  Ini: TIniFile;
begin
  if GServico = nil then
  begin
    Ini := TIniFile.Create(ExtractFilePath(ParamStr(0)) + 'config.ini');
    try
      GPortal := TPortalClient.Create(
        Ini.ReadString('Portal', 'BaseUrl', 'https://dummyjson.com'),
        Ini.ReadString('Portal', 'Usuario', ''),
        Ini.ReadString('Portal', 'Senha', ''));
    finally
      Ini.Free;
    end;
    GRepo := TImportacaoRepository.Create(AConexao);
    GServico := TImportacaoService.Create(GPortal, GRepo);
  end;
  Result := GServico;
end;

initialization

finalization
  GServico.Free;
  GRepo.Free;
  GPortal.Free;

end.
