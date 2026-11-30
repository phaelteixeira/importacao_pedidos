program MockPortal;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.JSON, System.SyncObjs,
  IdContext, IdSocketHandle, IdCustomHTTPServer, IdHTTPServer;

type
  TLinha = record
    Cod: Integer;      // código do produto no portal
    Qtd: Integer;
    Preco: Double;     // preço unitário
    Liquido: Double;   // valor líquido da linha inteira
  end;

  TMockPortal = class
  private
    FServidor: TIdHTTPServer;
    FLock: TCriticalSection;
    FLiberar: TEvent;
    FAcessos: TStringList;      // tokens de acesso válidos
    FRenovacoes: TStringList;   // tokens de renovação válidos
    FGeracao: Integer;
    FLoginAceito: Boolean;
    FRenovacaoAceita: Boolean;
    FEspera: Integer;           // requisições presas na barreira
    procedure Log(const ATexto: string);
    procedure Responder(AResp: TIdHTTPResponseInfo; AStatus: Integer;
      const ACorpo: string; const ATipo: string = 'application/json');
    function EmitirTokens: string;
    function Montar(AId, AUserId: Integer;
      const ALinhas: TArray<TLinha>): string;
    function Carrinho(AId: Integer; out AJson: string): Boolean;
    procedure Barreira(AId: Integer);
    procedure Controle(const ADoc: string; AResp: TIdHTTPResponseInfo);
    procedure AoReceber(AContext: TIdContext; AReq: TIdHTTPRequestInfo;
      AResp: TIdHTTPResponseInfo);
  public
    constructor Create(APorta: Integer);
    destructor Destroy; override;
  end;

function L(ACod, AQtd: Integer; APreco, ALiquido: Double): TLinha;
begin
  Result.Cod := ACod;
  Result.Qtd := AQtd;
  Result.Preco := APreco;
  Result.Liquido := ALiquido;
end;

{ TMockPortal }

constructor TMockPortal.Create(APorta: Integer);
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FLiberar := TEvent.Create(nil, True, False, '');
  FAcessos := TStringList.Create;
  FRenovacoes := TStringList.Create;
  FLoginAceito := True;
  FRenovacaoAceita := True;

  FServidor := TIdHTTPServer.Create(nil);
  with FServidor.Bindings.Add do
  begin
    IP := '127.0.0.1';   // só a própria máquina enxerga este servidor
    Port := APorta;
  end;
  FServidor.OnCommandGet := AoReceber;
  FServidor.Active := True;
end;

destructor TMockPortal.Destroy;
begin
  FServidor.Active := False;
  FServidor.Free;
  FRenovacoes.Free;
  FAcessos.Free;
  FLiberar.Free;
  FLock.Free;
  inherited;
end;

procedure TMockPortal.Log(const ATexto: string);
begin
  FLock.Enter;
  try
    Writeln(FormatDateTime('hh:nn:ss.zzz', Now) + ' ' + ATexto);
  finally
    FLock.Leave;
  end;
end;

procedure TMockPortal.Responder(AResp: TIdHTTPResponseInfo; AStatus: Integer;
  const ACorpo, ATipo: string);
begin
  AResp.ResponseNo := AStatus;
  AResp.ContentType := ATipo;
  AResp.CharSet := 'utf-8';
  AResp.ContentText := ACorpo;
  AResp.CloseConnection := True;
end;

// Emite um par de tokens novo (chamar com FLock já travado)
function TMockPortal.EmitirTokens: string;
var
  Acesso, Renovacao: string;
begin
  Inc(FGeracao);
  Acesso := Format('acc-%d', [FGeracao]);
  Renovacao := Format('ref-%d', [FGeracao]);
  FAcessos.Add(Acesso);
  FRenovacoes.Add(Renovacao);
  Result := Format('{"accessToken":"%s","refreshToken":"%s"}',
    [Acesso, Renovacao]);
end;

function TMockPortal.Montar(AId, AUserId: Integer;
  const ALinhas: TArray<TLinha>): string;
var
  Fmt: TFormatSettings;
  Raiz, Prod: TJSONObject;
  Arr: TJSONArray;
  Linha: TLinha;
  Total, TotalLiq: Double;
  TotalQtd: Integer;
begin
  Fmt := TFormatSettings.Invariant;   // ponto decimal, como o portal real
  Total := 0;
  TotalLiq := 0;
  TotalQtd := 0;
  Raiz := TJSONObject.Create;
  try
    Raiz.AddPair('id', TJSONNumber.Create(AId));
    Arr := TJSONArray.Create;
    Raiz.AddPair('products', Arr);
    for Linha in ALinhas do
    begin
      Prod := TJSONObject.Create;
      Prod.AddPair('id', TJSONNumber.Create(Linha.Cod));
      Prod.AddPair('title', 'Produto simulado ' + Linha.Cod.ToString);
      Prod.AddPair('price',
        TJSONNumber.Create(FormatFloat('0.00', Linha.Preco, Fmt)));
      Prod.AddPair('quantity', TJSONNumber.Create(Linha.Qtd));
      Prod.AddPair('total', TJSONNumber.Create(
        FormatFloat('0.00', Linha.Preco * Linha.Qtd, Fmt)));
      Prod.AddPair('discountedTotal',
        TJSONNumber.Create(FormatFloat('0.00', Linha.Liquido, Fmt)));
      Arr.AddElement(Prod);
      Total := Total + Linha.Preco * Linha.Qtd;
      TotalLiq := TotalLiq + Linha.Liquido;
      TotalQtd := TotalQtd + Linha.Qtd;
    end;
    Raiz.AddPair('total', TJSONNumber.Create(FormatFloat('0.00', Total, Fmt)));
    Raiz.AddPair('discountedTotal',
      TJSONNumber.Create(FormatFloat('0.00', TotalLiq, Fmt)));
    Raiz.AddPair('userId', TJSONNumber.Create(AUserId));
    Raiz.AddPair('totalProducts', TJSONNumber.Create(Length(ALinhas)));
    Raiz.AddPair('totalQuantity', TJSONNumber.Create(TotalQtd));
    Result := Raiz.ToJSON;
  finally
    Raiz.Free;
  end;
end;

// Pedidos simulados. Qualquer outro número devolve 404.
function TMockPortal.Carrinho(AId: Integer; out AJson: string): Boolean;
var
  UserId: Integer;
  Linhas: TArray<TLinha>;
begin
  AJson := '';
  Result := True;
  UserId := 1;
  case AId of
    1:   // o pedido 1 da DummyJSON (roteiro principal e CA11)
      Linhas := [L(162, 4, 29.99, 105.41), L(113, 3, 3999.99, 10547.97),
                 L(122, 3, 299.99, 839.76), L(138, 2, 8.99, 17.67)];
    901: // CA10a/b: produto conhecido + produto 9999 ausente
      Linhas := [L(113, 1, 3999.99, 3999.99), L(9999, 1, 10.00, 10.00)];
    902: // CA10c a CA10f: cliente 9999 ausente
      begin
        UserId := 9999;
        Linhas := [L(113, 1, 3999.99, 3999.99)];
      end;
    911, 912, 913:   // CA12 e CA14: 4 unidades do produto 113
      Linhas := [L(113, 4, 3999.99, 15999.96)];
    921, 951, 952, 953:   // pedidos simples (CA13 e CA08)
      Linhas := [L(138, 1, 8.99, 8.99)];
  else
    Exit(False);
  end;
  AJson := Montar(AId, UserId, Linhas);
end;

// Segura as respostas dos pedidos 911, 912 e 921 até que DUAS requisições
// tenham chegado, e libera as duas juntas (simula importações simultâneas).
procedure TMockPortal.Barreira(AId: Integer);
begin
  if not ((AId = 911) or (AId = 912) or (AId = 921)) then
    Exit;

  FLock.Enter;
  try
    Inc(FEspera);
    Log(Format('  barreira: pedido %d aguardando (%d de 2)', [AId, FEspera]));
    if FEspera >= 2 then
      FLiberar.SetEvent;
  finally
    FLock.Leave;
  end;

  if FLiberar.WaitFor(15000) = wrTimeout then
    Log(Format('  barreira: tempo esgotado, liberando o pedido %d', [AId]));

  FLock.Enter;
  try
    Dec(FEspera);
    if FEspera <= 0 then
    begin
      FEspera := 0;
      FLiberar.ResetEvent;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TMockPortal.Controle(const ADoc: string; AResp: TIdHTTPResponseInfo);
var
  Msg: string;
begin
  FLock.Enter;
  try
    if SameText(ADoc, '/_mock/expirar') then
    begin
      FAcessos.Clear;
      Msg := 'Todos os tokens de acesso expiraram: a proxima consulta recebera 401.';
    end
    else if SameText(ADoc, '/_mock/refresh/recusar') then
    begin
      FRenovacaoAceita := False;
      Msg := 'Renovacao de sessao RECUSADA.';
    end
    else if SameText(ADoc, '/_mock/refresh/aceitar') then
    begin
      FRenovacaoAceita := True;
      Msg := 'Renovacao de sessao ACEITA.';
    end
    else if SameText(ADoc, '/_mock/login/recusar') then
    begin
      FLoginAceito := False;
      Msg := 'Login RECUSADO.';
    end
    else if SameText(ADoc, '/_mock/login/aceitar') then
    begin
      FLoginAceito := True;
      Msg := 'Login ACEITO.';
    end
    else if SameText(ADoc, '/_mock/reiniciar') then
    begin
      FLoginAceito := True;
      FRenovacaoAceita := True;
      Msg := 'Login e renovacao voltaram a ser aceitos.';
    end
    else if SameText(ADoc, '/_mock/estado') then
      Msg := Format('login aceito=%s; renovacao aceita=%s; tokens de acesso ' +
        'validos=%d; tokens de renovacao validos=%d',
        [BoolToStr(FLoginAceito, True), BoolToStr(FRenovacaoAceita, True),
         FAcessos.Count, FRenovacoes.Count])
    else
      Msg := 'Comando desconhecido.';
  finally
    FLock.Leave;
  end;
  Log('  -> ' + Msg);
  Responder(AResp, 200, Msg, 'text/plain');
end;

procedure TMockPortal.AoReceber(AContext: TIdContext; AReq: TIdHTTPRequestInfo;
  AResp: TIdHTTPResponseInfo);
var
  Doc, Corpo, Json, Cabecalho, Tok: string;
  Id: Integer;
  Fluxo: TStringStream;
  Valor: TJSONValue;
  Valido: Boolean;
  Posicao: Integer;
begin
  Doc := AReq.Document;
  Log(AReq.Command + ' ' + Doc);

  if Doc.StartsWith('/_mock/') then
  begin
    Controle(Doc, AResp);
    Exit;
  end;

  // Corpo da requisição (POST)
  Corpo := '';
  if Assigned(AReq.PostStream) then
  begin
    Fluxo := TStringStream.Create('', TEncoding.UTF8);
    try
      AReq.PostStream.Position := 0;
      Fluxo.CopyFrom(AReq.PostStream, 0);
      Corpo := Fluxo.DataString;
    finally
      Fluxo.Free;
    end;
  end;

  // ---- Login
  if SameText(Doc, '/auth/login') then
  begin
    FLock.Enter;
    try
      if FLoginAceito then
      begin
        Responder(AResp, 200, EmitirTokens);
        Log('  -> 200 login aceito');
      end
      else
      begin
        Responder(AResp, 400, '{"message":"Invalid credentials"}');
        Log('  -> 400 login recusado');
      end;
    finally
      FLock.Leave;
    end;
    Exit;
  end;

  // ---- Renovação de sessão
  if SameText(Doc, '/auth/refresh') then
  begin
    Tok := '';
    Valor := TJSONObject.ParseJSONValue(Corpo);
    try
      if Valor is TJSONObject then
        TJSONObject(Valor).TryGetValue<string>('refreshToken', Tok);
    finally
      Valor.Free;
    end;
    FLock.Enter;
    try
      Posicao := FRenovacoes.IndexOf(Tok);
      if FRenovacaoAceita and (Tok <> '') and (Posicao >= 0) then
      begin
        FRenovacoes.Delete(Posicao);   // cada token de renovação vale uma vez
        Responder(AResp, 200, EmitirTokens);
        Log('  -> 200 renovacao aceita');
      end
      else
      begin
        Responder(AResp, 401, '{"message":"Invalid refresh token"}');
        Log('  -> 401 renovacao recusada');
      end;
    finally
      FLock.Leave;
    end;
    Exit;
  end;

  // ---- Consulta de pedido
  if Doc.StartsWith('/auth/carts/') then
  begin
    Id := StrToIntDef(Copy(Doc, Length('/auth/carts/') + 1, MaxInt), 0);

    Cabecalho := AReq.RawHeaders.Values['Authorization'];
    Tok := '';
    if Cabecalho.StartsWith('Bearer ') then
      Tok := Copy(Cabecalho, 8, MaxInt);
    FLock.Enter;

    try
      Valido := (Tok <> '') and (FAcessos.IndexOf(Tok) >= 0);
    finally
      FLock.Leave;
    end;

    if not Valido then
    begin
      Responder(AResp, 401, '{"message":"Token Expired!"}');
      Log('  -> 401 token invalido ou expirado');
      Exit;
    end;

    if Id = 503 then
    begin
      Responder(AResp, 503, '{"message":"Service Unavailable"}');
      Log('  -> 503 indisponivel');
      Exit;
    end;

    if not Carrinho(Id, Json) then
    begin
      Responder(AResp, 404,
        Format('{"message":"Cart with id ''%d'' not found"}', [Id]));
      Log('  -> 404 pedido nao encontrado');
      Exit;
    end;

    Barreira(Id);
    Responder(AResp, 200, Json);
    Log(Format('  -> 200 pedido %d', [Id]));
    Exit;
  end;

  Responder(AResp, 404, '{"message":"Rota desconhecida"}');
end;

var
  Porta: Integer;
  Portal: TMockPortal;
begin
  try
    Porta := StrToIntDef(ParamStr(1), 8080);
    Portal := TMockPortal.Create(Porta);
    try
      Writeln('Portal simulado em http://127.0.0.1:' + Porta.ToString);
      Writeln('Pedidos: 1 | 901 | 902 | 911 912 913 | 921 | 951 952 953 | 503 (erro 503)');
      Writeln('Qualquer outro numero devolve 404.');
      Writeln('Controle (abra no navegador): /_mock/estado /_mock/expirar');
      Writeln('  /_mock/refresh/recusar /_mock/refresh/aceitar');
      Writeln('  /_mock/login/recusar /_mock/login/aceitar /_mock/reiniciar');
      Writeln('Pressione ENTER para encerrar.');
      Writeln;
      Readln;
    finally
      Portal.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln('Erro: ', E.Message);
      Readln;
    end;
  end;
end.
