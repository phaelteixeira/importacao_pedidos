unit uPortalClient;

interface

uses
  System.SysUtils, System.Classes, System.JSON,
  System.Net.HttpClient, System.Net.URLClient;

type
  TResultadoPortal = (
    rpOk,
    rpNaoEncontrado,
    rpFalhaAutenticacao,
    rpFalhaComunicacao,
    rpRespostaInvalida
  );

  TPortalClient = class
  private
    FBaseUrl: string;
    FUsuario: string;
    FSenha: string;
    FAccessToken: string;   // só na memória, nunca gravar em arquivo/banco/log
    FRefreshToken: string;  // idem
    FUltimoErro: string;    // causa da última falha de comunicação
    function Enviar(const AMetodo, ARota, ACorpo: string;
      out AStatus: Integer; out AResposta: string): Boolean;
    function GuardarTokens(const AResposta: string): Boolean;
    function Login(out AStatus: Integer): Boolean;
    function RenovarSessao(out AStatus: Integer): Boolean;
    function FalhaDeSessao(AStatus: Integer; const AEtapa: string;
      out AMensagem: string): TResultadoPortal;
    function FalhaDeComunicacao(const AEtapa: string;
      out AMensagem: string): TResultadoPortal;
  public
    constructor Create(const ABaseUrl, AUsuario, ASenha: string);
    function ConsultarVenda(AId: Integer;
      out AJson, AMensagem: string): TResultadoPortal;
  end;

implementation

constructor TPortalClient.Create(const ABaseUrl, AUsuario, ASenha: string);
begin
  inherited Create;
  FBaseUrl := ABaseUrl.TrimRight(['/']);
  FUsuario := AUsuario;
  FSenha := ASenha;
end;

function TPortalClient.Enviar(const AMetodo, ARota, ACorpo: string;
  out AStatus: Integer; out AResposta: string): Boolean;
var
  Http: THTTPClient;
  Corpo: TStringStream;
  Resp: IHTTPResponse;
begin
  // Result = False significa "não conseguiu nem falar com o servidor"
  Result := False;
  AStatus := 0;
  AResposta := '';
  FUltimoErro := '';
  Http := THTTPClient.Create;
  try
    Http.ConnectionTimeout := 10000;
    Http.ResponseTimeout := 20000;
    try
      if AMetodo = 'POST' then
      begin
        Corpo := TStringStream.Create(ACorpo, TEncoding.UTF8);
        try
          Http.ContentType := 'application/json';
          Resp := Http.Post(FBaseUrl + ARota, Corpo);
        finally
          Corpo.Free;
        end;
      end
      else
        Resp := Http.Get(FBaseUrl + ARota, nil,
          [TNetHeader.Create('Authorization', 'Bearer ' + FAccessToken)]);
      AStatus := Resp.StatusCode;
      AResposta := Resp.ContentAsString(TEncoding.UTF8);
      Result := True;
    except
      on E: Exception do
      begin
        FUltimoErro := E.Message;   // guarda a causa (timeout, host, etc.)
        AResposta := E.Message;
      end;
    end;
  finally
    Http.Free;
  end;
end;

function TPortalClient.GuardarTokens(const AResposta: string): Boolean;
var
  Valor: TJSONValue;
  Obj: TJSONObject;
  Acesso, Renovacao: string;
begin
  Result := False;
  Valor := TJSONObject.ParseJSONValue(AResposta);
  try
    if not (Valor is TJSONObject) then
      Exit;
    Obj := TJSONObject(Valor);
    if Obj.TryGetValue<string>('accessToken', Acesso) and
       Obj.TryGetValue<string>('refreshToken', Renovacao) and
       (Acesso <> '') and (Renovacao <> '') then
    begin
      FAccessToken := Acesso;
      FRefreshToken := Renovacao;
      Result := True;
    end;
  finally
    Valor.Free;
  end;
end;

function TPortalClient.Login(out AStatus: Integer): Boolean;
var
  Obj: TJSONObject;
  Corpo, Resposta: string;
begin
  Result := False;
  FAccessToken := '';
  FRefreshToken := '';
  Obj := TJSONObject.Create;
  try
    Obj.AddPair('username', FUsuario);
    Obj.AddPair('password', FSenha);
    Corpo := Obj.ToJSON;
  finally
    Obj.Free;
  end;
  if Enviar('POST', '/auth/login', Corpo, AStatus, Resposta)
     and (AStatus = 200) then
    Result := GuardarTokens(Resposta);
end;

function TPortalClient.RenovarSessao(out AStatus: Integer): Boolean;
var
  Obj: TJSONObject;
  Corpo, Resposta: string;
begin
  Result := False;
  Obj := TJSONObject.Create;
  try
    Obj.AddPair('refreshToken', FRefreshToken);
    Corpo := Obj.ToJSON;
  finally
    Obj.Free;
  end;
  if Enviar('POST', '/auth/refresh', Corpo, AStatus, Resposta)
     and (AStatus = 200) then
    Result := GuardarTokens(Resposta);
end;

function TPortalClient.FalhaDeComunicacao(const AEtapa: string;
  out AMensagem: string): TResultadoPortal;
var
  Causa: string;
begin
  Causa := Trim(FUltimoErro);
  if Causa = '' then
    Causa := 'sem detalhes disponíveis';
  AMensagem := Format('Falha de comunicação com o portal na etapa "%s": %s',
    [AEtapa, Causa]);
  Result := rpFalhaComunicacao;
end;

function TPortalClient.FalhaDeSessao(AStatus: Integer; const AEtapa: string;
  out AMensagem: string): TResultadoPortal;
begin
  if AStatus = 0 then
    Result := FalhaDeComunicacao(AEtapa, AMensagem)   // nem chegou ao portal
  else
  begin
    if AStatus = 200 then
      AMensagem := Format('Falha de autenticação na etapa "%s": a resposta ' +
        'do portal não trouxe os tokens de acesso.', [AEtapa])
    else
      AMensagem := Format('Falha de autenticação na etapa "%s": o portal ' +
        'respondeu com status %d.', [AEtapa, AStatus]);
    Result := rpFalhaAutenticacao;
  end;
end;

function TPortalClient.ConsultarVenda(AId: Integer;
  out AJson, AMensagem: string): TResultadoPortal;
var
  Status: Integer;
  Rota: string;
begin
  AJson := '';
  AMensagem := '';
  Rota := '/auth/carts/' + AId.ToString;

  // 1) Ainda não há sessão? Faz o login primeiro.
  if (FAccessToken = '') and not Login(Status) then
    Exit(FalhaDeSessao(Status, 'login', AMensagem));

  // 2) Primeira consulta
  if not Enviar('GET', Rota, '', Status, AJson) then
  begin
    AJson := '';
    Exit(FalhaDeComunicacao('consulta do pedido', AMensagem));
  end;

  // 3) Se veio 401: renova a sessão e repete a consulta UMA vez só
  if Status = 401 then
  begin
    if not RenovarSessao(Status) then
      Exit(FalhaDeSessao(Status, 'renovação da sessão', AMensagem));
    if not Enviar('GET', Rota, '', Status, AJson) then
    begin
      AJson := '';
      Exit(FalhaDeComunicacao('consulta repetida após renovar a sessão',
        AMensagem));
    end;
    if Status = 401 then
    begin
      AJson := '';
      AMensagem := 'Falha de autenticação na etapa "consulta repetida após ' +
        'renovar a sessão": o portal respondeu 401 novamente.';
      Exit(rpFalhaAutenticacao);
    end;
  end;

  // 4) Interpretar o resultado
  case Status of
    200:
      Result := rpOk;
    404:
      begin
        AJson := '';
        AMensagem := Format('Pedido %d não encontrado no portal (a consulta ' +
          'retornou 404).', [AId]);
        Result := rpNaoEncontrado;
      end;
  else
    AJson := '';
    AMensagem := Format('O portal respondeu com status inesperado (%d) na ' +
      'consulta do pedido %d.', [Status, AId]);
    Result := rpFalhaComunicacao;
  end;
end;

end.
