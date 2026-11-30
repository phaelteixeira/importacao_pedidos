object Main_Screen: TMain_Screen
  Left = 0
  Top = 0
  Caption = 'Tela Principal'
  ClientHeight = 501
  ClientWidth = 859
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  WindowState = wsMaximized
  OnCloseQuery = FormCloseQuery
  OnShow = FormShow
  TextHeight = 15
  object pnlMenu: TPanel
    Left = 0
    Top = 53
    Width = 220
    Height = 429
    Align = alLeft
    TabOrder = 0
    object btnMenuClientes: TBitBtn
      Left = 1
      Top = 1
      Width = 218
      Height = 25
      Align = alTop
      Caption = 'Clientes'
      TabOrder = 0
      OnClick = btnMenuClientesClick
    end
    object btnMenuEstoque: TBitBtn
      Left = 1
      Top = 26
      Width = 218
      Height = 25
      Align = alTop
      Caption = 'Estoque'
      TabOrder = 1
      OnClick = btnMenuEstoqueClick
    end
    object btnMenuImportar: TBitBtn
      Left = 1
      Top = 51
      Width = 218
      Height = 25
      Align = alTop
      Caption = 'Importar Venda'
      TabOrder = 2
      OnClick = btnMenuImportarClick
    end
    object btnMenuHistorico: TBitBtn
      Left = 1
      Top = 76
      Width = 218
      Height = 25
      Align = alTop
      Caption = 'Hist'#243'rico de Importa'#231#245'es'
      TabOrder = 3
      OnClick = btnMenuHistoricoClick
    end
    object btnMenuSair: TBitBtn
      Left = 1
      Top = 101
      Width = 218
      Height = 25
      Align = alTop
      Caption = 'Sair'
      TabOrder = 4
      OnClick = btnMenuSairClick
    end
  end
  object pnlConteudo: TPanel
    Left = 220
    Top = 53
    Width = 639
    Height = 429
    Align = alClient
    TabOrder = 1
  end
  object pnlTopo: TPanel
    Left = 0
    Top = 0
    Width = 859
    Height = 53
    Align = alTop
    TabOrder = 2
  end
  object barStatus: TStatusBar
    Left = 0
    Top = 482
    Width = 859
    Height = 19
    Panels = <>
  end
end
