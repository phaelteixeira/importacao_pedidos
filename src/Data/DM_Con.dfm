object DataModule2: TDataModule2
  OnCreate = DataModuleCreate
  Height = 480
  Width = 640
  object FDConexao: TFDConnection
    Params.Strings = (
      'CharacterSet=UTF8'
      'Port=3050'
      'Protocol=TCPIP'
      'Server=127.0.0.1'
      'DriverID=FB'
      'User_Name=sysdba')
    LoginPrompt = False
    Left = 184
    Top = 120
  end
  object FDDriverFB: TFDPhysFBDriverLink
    VendorLib = 'C:\Program Files\Firebird\Firebird_5_0\fbclient.dll'
    Left = 296
    Top = 120
  end
  object FDWait: TFDGUIxWaitCursor
    Provider = 'Forms'
    Left = 408
    Top = 120
  end
end
