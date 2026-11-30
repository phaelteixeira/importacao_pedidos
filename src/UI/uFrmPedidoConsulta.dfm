object FrmPedidoConsulta: TFrmPedidoConsulta
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Consulta do pedido'
  ClientHeight = 500
  ClientWidth = 820
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poMainFormCenter
  TextHeight = 15
  object pnlCabecalho: TPanel
    Left = 0
    Top = 0
    Width = 820
    Height = 110
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object lblPedido: TLabel
      Left = 16
      Top = 16
      Width = 5
      Height = 25
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -19
      Font.Name = 'Segoe UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblCliente: TLabel
      Left = 16
      Top = 47
      Width = 3
      Height = 15
    end
    object lblData: TLabel
      Left = 16
      Top = 68
      Width = 3
      Height = 15
    end
  end
  object pnlRodape: TPanel
    Left = 0
    Top = 440
    Width = 820
    Height = 60
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 1
    ExplicitTop = 459
    object lblTotal: TLabel
      Left = 16
      Top = 8
      Width = 4
      Height = 21
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Segoe UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object btnFechar: TButton
      Left = 328
      Top = 8
      Width = 75
      Height = 25
      Cancel = True
      Caption = 'Fechar'
      Default = True
      ModalResult = 2
      TabOrder = 0
    end
  end
  object gridItens: TDBGrid
    Left = 0
    Top = 110
    Width = 820
    Height = 330
    Align = alClient
    DataSource = dsItens
    Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit, dgTitleClick, dgTitleHotTrack]
    ReadOnly = True
    TabOrder = 2
    TitleFont.Charset = DEFAULT_CHARSET
    TitleFont.Color = clWindowText
    TitleFont.Height = -12
    TitleFont.Name = 'Segoe UI'
    TitleFont.Style = []
  end
  object qryCab: TFDQuery
    Left = 768
    Top = 24
  end
  object qryItens: TFDQuery
    Left = 768
    Top = 80
  end
  object dsItens: TDataSource
    DataSet = qryItens
    Left = 768
    Top = 136
  end
end
