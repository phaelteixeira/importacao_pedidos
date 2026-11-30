unit uEstoqueRepository;

interface

uses
  System.SysUtils, Data.DB, FireDAC.Comp.Client;

type
  TEstoqueRepository = class
  private
    FConexao: TFDConnection;
    function NovaQuery(const ASql: string): TFDQuery;
  public
    constructor Create(AConexao: TFDConnection);
    // Devolve True se ajustou. AMensagem explica o resultado em qualquer caso.
    function AjustarFisico(AProdutoId: Integer; AEntrada: Boolean;
      AQuantidade: Integer; const AMotivo: string;
      out AMensagem: string): Boolean;
  end;

implementation

constructor TEstoqueRepository.Create(AConexao: TFDConnection);
begin
  inherited Create;
  FConexao := AConexao;
end;

function TEstoqueRepository.NovaQuery(const ASql: string): TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := FConexao;
  Result.SQL.Text := ASql;
end;

function TEstoqueRepository.AjustarFisico(AProdutoId: Integer;
  AEntrada: Boolean; AQuantidade: Integer; const AMotivo: string;
  out AMensagem: string): Boolean;
var
  Qry: TFDQuery;
  Delta, Fisico, Reservado, Posterior: Integer;
  Tipo: string;
  Existe: Boolean;
begin
  Result := False;
  AMensagem := '';
  Posterior := 0;

  // Entrada soma, saída subtrai
  if AEntrada then
  begin
    Delta := AQuantidade;
    Tipo := 'ENTRADA';
  end
  else
  begin
    Delta := -AQuantidade;
    Tipo := 'SAIDA';
  end;

  FConexao.StartTransaction;
  try
    Qry := NovaQuery('');
    try
      // 1) O produto tem linha em ESTOQUE? Só uma entrada pode criá-la.
      Qry.SQL.Text := 'SELECT 1 FROM ESTOQUE WHERE PRODUTO_ID = :ID';
      Qry.ParamByName('ID').AsInteger := AProdutoId;
      Qry.Open;
      Existe := not Qry.IsEmpty;
      Qry.Close;

      if not Existe then
      begin
        if not AEntrada then
        begin
          FConexao.Rollback;
          AMensagem := Format('Saída recusada: quantidade solicitada %d, ' +
            'saldo disponível 0 (produto sem estoque).', [AQuantidade]);
          Exit;
        end;
        Qry.SQL.Text :=
          'INSERT INTO ESTOQUE (PRODUTO_ID, QTD_FISICA, QTD_RESERVADA) ' +
          'VALUES (:ID, 0, 0)';
        Qry.ParamByName('ID').AsInteger := AProdutoId;
        Qry.ExecSQL;
      end;

      // 2) Ajusta o físico, desde que não fique abaixo do reservado
      Qry.SQL.Text :=
        'UPDATE ESTOQUE SET QTD_FISICA = QTD_FISICA + :DELTA ' +
        'WHERE PRODUTO_ID = :ID AND (QTD_FISICA + :DELTA) >= QTD_RESERVADA';
      Qry.ParamByName('DELTA').AsInteger := Delta;
      Qry.ParamByName('ID').AsInteger := AProdutoId;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        // Não alterou nada: busca os números atuais para explicar o motivo
        Qry.SQL.Text :=
          'SELECT QTD_FISICA, QTD_RESERVADA FROM ESTOQUE ' +
          'WHERE PRODUTO_ID = :ID';
        Qry.ParamByName('ID').AsInteger := AProdutoId;
        Qry.Open;
        Fisico := Qry.FieldByName('QTD_FISICA').AsInteger;
        Reservado := Qry.FieldByName('QTD_RESERVADA').AsInteger;
        Qry.Close;
        FConexao.Rollback;
        AMensagem := Format('Saída recusada: quantidade solicitada %d, ' +
          'saldo disponível %d.', [AQuantidade, Fisico - Reservado]);
        Exit;
      end;

      // 3) Lê o físico novo (a linha está travada por esta transação)
      Qry.SQL.Text := 'SELECT QTD_FISICA FROM ESTOQUE WHERE PRODUTO_ID = :ID';
      Qry.ParamByName('ID').AsInteger := AProdutoId;
      Qry.Open;
      Posterior := Qry.Fields[0].AsInteger;
      Qry.Close;

      // 4) Registra a movimentação (histórico do ajuste)
      Qry.SQL.Text :=
        'INSERT INTO MOVIMENTO_ESTOQUE (ID, PRODUTO_ID, DATA_HORA, TIPO, ' +
        ' QUANTIDADE, MOTIVO, FISICO_ANTERIOR, FISICO_POSTERIOR) ' +
        'VALUES (NEXT VALUE FOR GEN_MOVIMENTO, :PRODUTO, CURRENT_TIMESTAMP, ' +
        ' :TIPO, :QTD, :MOTIVO, :ANTERIOR, :POSTERIOR)';
      Qry.ParamByName('PRODUTO').AsInteger := AProdutoId;
      Qry.ParamByName('TIPO').AsString := Tipo;
      Qry.ParamByName('QTD').AsInteger := AQuantidade;
      Qry.ParamByName('MOTIVO').AsString := Copy(Trim(AMotivo), 1, 200);
      Qry.ParamByName('ANTERIOR').AsInteger := Posterior - Delta;
      Qry.ParamByName('POSTERIOR').AsInteger := Posterior;
      Qry.ExecSQL;
    finally
      Qry.Free;
    end;

    FConexao.Commit;
    Result := True;
    AMensagem := Format('Estoque ajustado. Físico atual: %d.', [Posterior]);
  except
    on E: Exception do
    begin
      if FConexao.InTransaction then
        FConexao.Rollback;
      AMensagem := 'Falha ao ajustar o estoque: ' + E.Message;
    end;
  end;
end;

end.
