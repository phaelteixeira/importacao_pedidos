object FrameHistorico: TFrameHistorico
  Left = 0
  Top = 0
  Width = 891
  Height = 521
  TabOrder = 0
  object pnlTopo: TPanel
    Left = 0
    Top = 0
    Width = 891
    Height = 60
    Align = alTop
    TabOrder = 0
    ExplicitLeft = 16
    object lblStatus: TLabel
      Left = 8
      Top = 8
      Width = 32
      Height = 15
      Caption = 'Status'
    end
    object lblPedido: TLabel
      Left = 208
      Top = 8
      Width = 37
      Height = 15
      Caption = 'Pedido'
    end
    object cbStatus: TComboBox
      Left = 46
      Top = 5
      Width = 145
      Height = 23
      Style = csDropDownList
      TabOrder = 0
      OnChange = cbStatusChange
    end
    object edtPedido: TEdit
      Left = 251
      Top = 5
      Width = 121
      Height = 23
      NumbersOnly = True
      TabOrder = 1
      OnChange = edtPedidoChange
    end
    object btnAtualizar: TButton
      Left = 378
      Top = 4
      Width = 75
      Height = 25
      Caption = 'Atualizar'
      TabOrder = 2
      OnClick = btnAtualizarClick
    end
    object btnRetentar: TButton
      Left = 459
      Top = 4
      Width = 118
      Height = 25
      Caption = 'Tentar novamente'
      TabOrder = 3
      OnClick = btnRetentarClick
    end
    object btnConsultar: TButton
      Left = 583
      Top = 4
      Width = 114
      Height = 25
      Caption = 'Consultar pedido'
      TabOrder = 4
      OnClick = btnConsultarClick
    end
    object btnCadastrarCliente: TButton
      Left = 703
      Top = 4
      Width = 114
      Height = 25
      Caption = 'Cadastrar cliente'
      TabOrder = 5
      OnClick = btnCadastrarClienteClick
    end
  end
  object pnlDetalhe: TPanel
    Left = 0
    Top = 361
    Width = 891
    Height = 160
    Align = alBottom
    TabOrder = 1
    ExplicitTop = 439
    ExplicitWidth = 640
    object lblDetalhe: TLabel
      Left = 1
      Top = 1
      Width = 889
      Height = 15
      Align = alTop
      Caption = 'Motivo / detalhes da tentativa selecionada'
      ExplicitLeft = 16
      ExplicitTop = 16
      ExplicitWidth = 223
    end
    object lblDica: TLabel
      Left = 1
      Top = 144
      Width = 889
      Height = 15
      Align = alBottom
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clDarkred
      Font.Height = -12
      Font.Name = 'Segoe UI'
      Font.Style = []
      ParentFont = False
      ExplicitWidth = 3
    end
    object memMensagem: TDBMemo
      Left = 1
      Top = 16
      Width = 889
      Height = 128
      Align = alClient
      DataField = 'MENSAGEM'
      DataSource = dsHistorico
      ReadOnly = True
      ScrollBars = ssVertical
      TabOrder = 0
      ExplicitTop = 10
      ExplicitWidth = 638
    end
  end
  object gridHistorico: TDBGrid
    Left = 0
    Top = 60
    Width = 891
    Height = 301
    Align = alClient
    DataSource = dsHistorico
    Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit, dgTitleClick, dgTitleHotTrack]
    ReadOnly = True
    TabOrder = 2
    TitleFont.Charset = DEFAULT_CHARSET
    TitleFont.Color = clWindowText
    TitleFont.Height = -12
    TitleFont.Name = 'Segoe UI'
    TitleFont.Style = []
  end
  object qryHistorico: TFDQuery
    AfterScroll = qryHistoricoAfterScroll
    Connection = DataModule2.FDConexao
    Left = 848
    Top = 96
  end
  object dsHistorico: TDataSource
    DataSet = qryHistorico
    Left = 848
    Top = 152
  end
end
