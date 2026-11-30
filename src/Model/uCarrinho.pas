unit uCarrinho;

interface

uses
  System.SysUtils, System.Generics.Collections, System.JSON, System.Math;

type
  TItemCarrinho = record
    Sequencia: Integer;        // 1, 2, 3... na ordem recebida
    ProdutoCodPortal: Integer; // products[].id do portal
    Quantidade: Integer;
    PrecoUnitario: Currency;
    TotalLiquido: Currency;    // valor líquido da linha inteira
  end;

  TCarrinho = class
  private
    class function Arredondar(AValor: Double): Currency;
    class function LerItem(const AValor: TJSONValue; ASequencia: Integer;
      out AItem: TItemCarrinho): Boolean;
  public
    CodPortal: Integer;  // id do carrinho no portal
    UserId: Integer;     // userId do portal (CLIENTE.COD_PORTAL)
    Itens: TList<TItemCarrinho>;
    constructor Create;
    destructor Destroy; override;
    function TotalLiquido: Currency;
    class function TentarLer(const AJson: string; out ACarrinho: TCarrinho;
      out AMensagem: string): Boolean;
  end;

implementation

constructor TCarrinho.Create;
begin
  inherited Create;
  Itens := TList<TItemCarrinho>.Create;
end;

destructor TCarrinho.Destroy;
begin
  Itens.Free;
  inherited;
end;

class function TCarrinho.Arredondar(AValor: Double): Currency;
begin
  // 2 casas decimais, arredondando meio para cima
  Result := SimpleRoundTo(AValor, -2);
end;

function TCarrinho.TotalLiquido: Currency;
var
  Item: TItemCarrinho;
begin
  // soma das linhas JÁ arredondadas, para bater com o que será gravado
  Result := 0;
  for Item in Itens do
    Result := Result + Item.TotalLiquido;
end;

class function TCarrinho.LerItem(const AValor: TJSONValue;
  ASequencia: Integer; out AItem: TItemCarrinho): Boolean;
var
  Obj: TJSONObject;
  Preco, Liquido: Double;
begin
  Result := False;
  if not (AValor is TJSONObject) then
    Exit;
  Obj := TJSONObject(AValor);
  AItem.Sequencia := ASequencia;
  if not (Obj.TryGetValue<Integer>('id', AItem.ProdutoCodPortal) and
          Obj.TryGetValue<Integer>('quantity', AItem.Quantidade) and
          Obj.TryGetValue<Double>('price', Preco) and
          Obj.TryGetValue<Double>('discountedTotal', Liquido)) then
    Exit;
  if AItem.Quantidade <= 0 then
    Exit;
  AItem.PrecoUnitario := Arredondar(Preco);
  AItem.TotalLiquido := Arredondar(Liquido);
  Result := True;
end;

class function TCarrinho.TentarLer(const AJson: string;
  out ACarrinho: TCarrinho; out AMensagem: string): Boolean;
var
  Valor: TJSONValue;
  Raiz: TJSONObject;
  Produtos: TJSONArray;
  Carrinho: TCarrinho;
  Item: TItemCarrinho;
  Id, UserId, I: Integer;
begin
  Result := False;
  ACarrinho := nil;
  AMensagem := '';
  Valor := TJSONObject.ParseJSONValue(AJson);
  try
    if not (Valor is TJSONObject) then
    begin
      AMensagem := 'A resposta do portal não é um JSON válido.';
      Exit;
    end;
    Raiz := TJSONObject(Valor);
    if not (Raiz.TryGetValue<Integer>('id', Id) and
            Raiz.TryGetValue<Integer>('userId', UserId) and
            Raiz.TryGetValue<TJSONArray>('products', Produtos))
       or (Produtos.Count = 0) then
    begin
      AMensagem := 'O pedido do portal não traz id, userId ou itens.';
      Exit;
    end;

    Carrinho := TCarrinho.Create;
    try
      Carrinho.CodPortal := Id;
      Carrinho.UserId := UserId;
      for I := 0 to Produtos.Count - 1 do
      begin
        if not LerItem(Produtos.Items[I], I + 1, Item) then
        begin
          AMensagem := Format('O item %d do pedido está incompleto ou inválido.',
            [I + 1]);
          Exit;
        end;
        Carrinho.Itens.Add(Item);
      end;
      ACarrinho := Carrinho;
      Carrinho := nil;  // entregue ao chamador: não liberar aqui
      Result := True;
    finally
      Carrinho.Free;    // só libera se deu algo errado
    end;
  finally
    Valor.Free;
  end;
end;

end.
