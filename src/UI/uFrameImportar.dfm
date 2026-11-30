object FrameImportar: TFrameImportar
  Left = 0
  Top = 0
  Width = 966
  Height = 591
  TabOrder = 0
  object lblRecentes: TLabel
    Left = 0
    Top = 330
    Width = 966
    Height = 15
    Align = alTop
    Caption = #218'ltimas importa'#231#245'es'
    ExplicitLeft = 16
    ExplicitTop = 350
    ExplicitWidth = 109
  end
  object pnlEntrada: TPanel
    Left = 0
    Top = 0
    Width = 966
    Height = 100
    Align = alTop
    TabOrder = 0
    ExplicitWidth = 640
    object lblTitulo: TLabel
      Left = 16
      Top = 16
      Width = 229
      Height = 25
      Caption = 'Importar venda do portal'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -19
      Font.Name = 'Segoe UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblPedido: TLabel
      Left = 16
      Top = 50
      Width = 101
      Height = 15
      Caption = 'N'#250'mero do pedido'
    end
    object edtPedido: TEdit
      Left = 123
      Top = 47
      Width = 122
      Height = 23
      NumbersOnly = True
      TabOrder = 0
      OnKeyPress = edtPedidoKeyPress
    end
    object btnImportar: TButton
      Left = 251
      Top = 46
      Width = 75
      Height = 25
      Caption = 'Importar'
      TabOrder = 1
      OnClick = btnImportarClick
    end
    object btnConsultar: TButton
      Left = 332
      Top = 46
      Width = 109
      Height = 25
      Caption = 'Consultar pedido'
      TabOrder = 2
      OnClick = btnConsultarClick
    end
  end
  object pnlResultado: TPanel
    Left = 0
    Top = 100
    Width = 966
    Height = 230
    Align = alTop
    TabOrder = 1
    object lblStatus: TLabel
      Left = 16
      Top = 24
      Width = 5
      Height = 25
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -19
      Font.Name = 'Segoe UI'
      Font.Style = [fsBold]
      ParentFont = False
      StyleElements = [seClient, seBorder]
    end
    object lblTentativa: TLabel
      Left = 16
      Top = 64
      Width = 3
      Height = 15
    end
    object lblOrientacao: TLabel
      Left = 1
      Top = 184
      Width = 964
      Height = 45
      Align = alBottom
      AutoSize = False
      WordWrap = True
      StyleElements = [seClient, seBorder]
      ExplicitLeft = 464
      ExplicitTop = 112
      ExplicitWidth = 3
    end
    object memResultado: TMemo
      Left = 16
      Top = 88
      Width = 185
      Height = 90
      Lines.Strings = (
        'memResultado')
      ReadOnly = True
      ScrollBars = ssVertical
      TabOrder = 0
    end
  end
  object gridRecentes: TDBGrid
    Left = 0
    Top = 345
    Width = 966
    Height = 246
    Align = alClient
    DataSource = dsRecentes
    Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit, dgTitleClick, dgTitleHotTrack]
    ReadOnly = True
    TabOrder = 2
    TitleFont.Charset = DEFAULT_CHARSET
    TitleFont.Color = clWindowText
    TitleFont.Height = -12
    TitleFont.Name = 'Segoe UI'
    TitleFont.Style = []
  end
  object qryRecentes: TFDQuery
    Connection = DataModule2.FDConexao
    Left = 912
    Top = 8
  end
  object dsRecentes: TDataSource
    DataSet = qryRecentes
    Left = 912
    Top = 64
  end
end
