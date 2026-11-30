unit DM_Con;

interface

uses
  System.SysUtils, System.Classes, FireDAC.Stan.Intf, FireDAC.Stan.Option,
  FireDAC.Stan.Error, FireDAC.UI.Intf, FireDAC.Phys.Intf, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Phys, FireDAC.Phys.FB,
  FireDAC.Phys.FBDef, FireDAC.VCLUI.Wait, FireDAC.Comp.UI, FireDAC.Phys.IBBase,
  Data.DB, FireDAC.Comp.Client, FireDAC.Stan.Param, FireDAC.DatS,
  FireDAC.DApt.Intf, FireDAC.DApt, FireDAC.Comp.DataSet, System.IniFiles;

type
  TDataModule2 = class(TDataModule)
    FDConexao: TFDConnection;
    FDDriverFB: TFDPhysFBDriverLink;
    FDWait: TFDGUIxWaitCursor;
    procedure DataModuleCreate(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  DataModule2: TDataModule2;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure TDataModule2.DataModuleCreate(Sender: TObject);
var
  Ini: TIniFile;
  Banco, Protocolo, VendorLib: string;
begin
  Ini := TIniFile.Create(ExtractFilePath(ParamStr(0)) + 'config.ini');
  try
    Banco := Trim(Ini.ReadString('Banco', 'Database', ''));
    if Banco = '' then
      raise Exception.Create('Configuração do banco ausente: informe ' +
        'Database na seção [Banco] do arquivo config.ini.');

    Protocolo := Trim(Ini.ReadString('Banco', 'Protocolo', 'TCPIP'));
    FDConexao.Connected := False;
    FDConexao.Params.Clear;
    FDConexao.Params.Add('DriverID=FB');
    FDConexao.Params.Add('Database=' + Banco);
    FDConexao.Params.Add('User_Name=' + Ini.ReadString('Banco', 'Usuario', 'SYSDBA'));
    FDConexao.Params.Add('Password=' + Ini.ReadString('Banco', 'Senha', ''));
    FDConexao.Params.Add('CharacterSet=' + Ini.ReadString('Banco', 'CharacterSet', 'UTF8'));
    FDConexao.Params.Add('Protocol=' + Protocolo);
    if not SameText(Protocolo, 'Local') then
    begin
      FDConexao.Params.Add('Server=' + Ini.ReadString('Banco', 'Servidor', 'localhost'));
      FDConexao.Params.Add('Port=' + Ini.ReadString('Banco', 'Porta', '3050'));
    end;

    VendorLib := Trim(Ini.ReadString('Banco', 'VendorLib', ''));
    if VendorLib <> '' then
      FDDriverFB.VendorLib := VendorLib;
  finally
    Ini.Free;
  end;

  FDConexao.LoginPrompt := False;
  // Se outra instância está alterando a mesma linha, ESPERA em vez de falhar.
  // Isso é o que faz as importações simultâneas serem decididas pelo banco.
  FDConexao.UpdateOptions.LockWait := True;
end;

end.
