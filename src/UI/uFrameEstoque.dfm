object FrameEstoque: TFrameEstoque
  Left = 0
  Top = 0
  Width = 803
  Height = 557
  TabOrder = 0
  object pgEstoque: TPageControl
    Left = 0
    Top = 0
    Width = 803
    Height = 557
    ActivePage = tabMovimentos
    Align = alClient
    TabOrder = 0
    ExplicitLeft = 8
    object tabLista: TTabSheet
      Caption = 'Estoque'
      object pnlTopo: TPanel
        Left = 0
        Top = 0
        Width = 795
        Height = 50
        Align = alTop
        TabOrder = 0
        ExplicitWidth = 632
        object edtBusca: TEdit
          Left = 16
          Top = 16
          Width = 169
          Height = 23
          TabOrder = 0
          OnChange = edtBuscaChange
        end
        object btnAjustar: TButton
          Left = 200
          Top = 16
          Width = 105
          Height = 25
          Caption = 'Ajustar estoque'
          TabOrder = 1
          OnClick = btnAjustarClick
        end
        object btnMovimentos: TButton
          Left = 311
          Top = 16
          Width = 106
          Height = 25
          Caption = 'Ver movimentos'
          TabOrder = 2
          OnClick = btnMovimentosClick
        end
      end
      object gridEstoque: TDBGrid
        Left = 0
        Top = 50
        Width = 795
        Height = 477
        Align = alClient
        DataSource = dsEstoque
        Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit, dgTitleClick, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 1
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -12
        TitleFont.Name = 'Segoe UI'
        TitleFont.Style = []
        OnDblClick = gridEstoqueDblClick
      end
    end
    object tabAjuste: TTabSheet
      Caption = 'Ajuste'
      ImageIndex = 1
      object lblProduto: TLabel
        Left = 16
        Top = 16
        Width = 62
        Height = 21
        Caption = 'Produto'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Segoe UI'
        Font.Style = [fsBold]
        ParentFont = False
      end
      object lblSaldo: TLabel
        Left = 16
        Top = 43
        Width = 43
        Height = 21
        Caption = 'Saldo'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Segoe UI'
        Font.Style = [fsBold]
        ParentFont = False
      end
      object lblQuantidade: TLabel
        Left = 16
        Top = 208
        Width = 62
        Height = 15
        Caption = 'Quantidade'
      end
      object lblMotivo: TLabel
        Left = 16
        Top = 240
        Width = 38
        Height = 15
        Caption = 'Motivo'
      end
      object tgTipo: TRadioGroup
        Left = 16
        Top = 70
        Width = 185
        Height = 105
        Caption = 'Tipo de ajuste'
        ItemIndex = 0
        Items.Strings = (
          'Entrada (aumenta o f'#237'sico)'
          'Sa'#237'da (diminui o f'#237'sico)')
        TabOrder = 0
      end
      object edtQuantidade: TEdit
        Left = 104
        Top = 205
        Width = 153
        Height = 23
        NumbersOnly = True
        TabOrder = 1
      end
      object edtMotivo: TEdit
        Left = 104
        Top = 237
        Width = 153
        Height = 23
        MaxLength = 200
        TabOrder = 2
      end
      object btnConfirmar: TButton
        Left = 152
        Top = 352
        Width = 105
        Height = 25
        Caption = 'Confimar ajuste'
        TabOrder = 3
        OnClick = btnConfirmarClick
      end
      object btnCancelar: TButton
        Left = 288
        Top = 352
        Width = 75
        Height = 25
        Caption = 'Cancelar'
        TabOrder = 4
        OnClick = btnCancelarClick
      end
    end
    object tabMovimentos: TTabSheet
      Caption = 'Movimentos'
      ImageIndex = 2
      object pnlTopoMov: TPanel
        Left = 0
        Top = 0
        Width = 795
        Height = 50
        Align = alTop
        TabOrder = 0
        object lblFiltroMov: TLabel
          Left = 8
          Top = 4
          Width = 3
          Height = 15
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWindowText
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          ParentFont = False
        end
        object btnTodosMov: TButton
          Left = 0
          Top = 19
          Width = 137
          Height = 25
          Caption = 'Todos os produtos'
          TabOrder = 0
          OnClick = btnTodosMovClick
        end
        object btnVoltarMov: TButton
          Left = 143
          Top = 19
          Width = 75
          Height = 25
          Caption = 'Voltar'
          TabOrder = 1
          OnClick = btnVoltarMovClick
        end
      end
      object gridMov: TDBGrid
        Left = 0
        Top = 50
        Width = 795
        Height = 477
        Align = alClient
        DataSource = dsMov
        Options = [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit, dgTitleClick, dgTitleHotTrack]
        ReadOnly = True
        TabOrder = 1
        TitleFont.Charset = DEFAULT_CHARSET
        TitleFont.Color = clWindowText
        TitleFont.Height = -12
        TitleFont.Name = 'Segoe UI'
        TitleFont.Style = []
      end
    end
  end
  object qryEstoque: TFDQuery
    Connection = DataModule2.FDConexao
    Left = 744
    Top = 56
  end
  object dsEstoque: TDataSource
    DataSet = qryEstoque
    Left = 744
    Top = 120
  end
  object qryMov: TFDQuery
    Connection = DataModule2.FDConexao
    Left = 744
    Top = 192
  end
  object dsMov: TDataSource
    DataSet = qryMov
    Left = 744
    Top = 256
  end
end
