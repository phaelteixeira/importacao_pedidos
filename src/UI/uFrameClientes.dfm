object FrameClientes: TFrameClientes
  Left = 0
  Top = 0
  Width = 640
  Height = 480
  TabOrder = 0
  object pgClientes: TPageControl
    Left = 0
    Top = 0
    Width = 640
    Height = 480
    ActivePage = tabForm
    Align = alClient
    TabOrder = 0
    object tabLista: TTabSheet
      Caption = 'Lista'
      object pnlTopo: TPanel
        Left = 0
        Top = 0
        Width = 632
        Height = 50
        Align = alTop
        TabOrder = 0
        object edtBusca: TEdit
          Left = 8
          Top = 8
          Width = 233
          Height = 23
          TabOrder = 0
          OnChange = edtBuscaChange
        end
        object btnNovo: TButton
          Left = 247
          Top = 7
          Width = 75
          Height = 25
          Caption = 'Novo'
          TabOrder = 1
          OnClick = btnNovoClick
        end
        object btnEditar: TButton
          Left = 328
          Top = 7
          Width = 75
          Height = 25
          Caption = 'Editar'
          TabOrder = 2
          OnClick = btnEditarClick
        end
      end
      object gridClientes: TDBGrid
        Left = 0
        Top = 50
        Width = 632
        Height = 400
        Align = alClient
        DataSource = dsClientes
        Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit, dgTitleClick, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 1
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -12
        TitleFont.Name = 'Segoe UI'
        TitleFont.Style = []
        OnDblClick = gridClientesDblClick
        Columns = <
          item
            Expanded = False
            FieldName = 'ID'
            Title.Caption = 'C'#243'digo interno'
            Width = 87
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'COD_PORTAL'
            Title.Caption = 'C'#243'digo Portal'
            Width = 142
            Visible = True
          end
          item
            Expanded = False
            FieldName = 'NOME'
            Title.Caption = 'Nome'
            Visible = True
          end>
      end
    end
    object tabForm: TTabSheet
      Caption = 'Cadastro'
      ImageIndex = 1
      object lblID: TLabel
        Left = 24
        Top = 40
        Width = 11
        Height = 15
        Caption = 'ID'
      end
      object lblNome: TLabel
        Left = 24
        Top = 152
        Width = 33
        Height = 15
        Caption = 'Nome'
      end
      object lblCodPortal: TLabel
        Left = 24
        Top = 96
        Width = 73
        Height = 15
        Caption = 'C'#243'digo Portal'
      end
      object lblAvisoCodigo: TLabel
        Left = 111
        Top = 122
        Width = 506
        Height = 21
        AutoSize = False
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clDarkred
        Font.Height = -12
        Font.Name = 'Segoe UI'
        Font.Style = []
        ParentFont = False
        WordWrap = True
        StyleElements = [seClient, seBorder]
      end
      object edtID: TEdit
        Left = 111
        Top = 37
        Width = 282
        Height = 23
        NumbersOnly = True
        TabOrder = 0
      end
      object edtNome: TEdit
        Left = 111
        Top = 149
        Width = 282
        Height = 23
        MaxLength = 100
        TabOrder = 2
      end
      object edtCodPortal: TEdit
        Left = 111
        Top = 93
        Width = 282
        Height = 23
        NumbersOnly = True
        TabOrder = 1
      end
      object btnSalvar: TButton
        Left = 143
        Top = 264
        Width = 75
        Height = 25
        Caption = 'Salvar'
        TabOrder = 3
        OnClick = btnSalvarClick
      end
      object btnCancelar: TButton
        Left = 272
        Top = 264
        Width = 75
        Height = 25
        Caption = 'Cancelar'
        TabOrder = 4
        OnClick = btnCancelarClick
      end
    end
  end
  object qryClientes: TFDQuery
    Connection = DataModule2.FDConexao
    SQL.Strings = (
      'SELECT *'
      '  FROM CLIENTE')
    Left = 560
    Top = 56
  end
  object dsClientes: TDataSource
    DataSet = qryClientes
    Left = 504
    Top = 56
  end
  object tmrBusca: TTimer
    Enabled = False
    Interval = 400
    OnTimer = tmrBuscaTimer
    Left = 560
    Top = 112
  end
end
