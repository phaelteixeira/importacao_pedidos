# Importação de pedidos B2B com reserva de estoque

Aplicação desktop em **Delphi (VCL)** com banco **Firebird 5.0** que importa vendas fechadas de um portal (API DummyJSON), reserva o estoque dos produtos, registra cada tentativa em um histórico e permite reprocessar as que falharam.

Telas: **Clientes**, **Estoque** (consulta, ajuste e movimentos), **Importar Venda** (com consulta do pedido) e **Histórico de Importações** (motivo da rejeição, reprocessamento, cadastro de cliente).

---

## 1. Versões, requisitos e dependências

### Versões utilizadas

| Componente                           | Versão                                                                     |
| ------------------------------------ | -------------------------------------------------------------------------- |
| Delphi                               | Embarcadero Delphi 13, Community Edition (versão exata: `37.0.60542.8024`) |
| Plataforma de compilação e testes    | Windows 64 bits (`dcc64`)                                                  |
| Firebird                             | 5.0 (versão exata: `5.0.4`)                                                |
| Sistema operacional                  | Windows `11`                                                               |
| Ferramenta de conferência (opcional) | HeidiSQL                                                                   |

### Dependências

- **Nenhuma biblioteca de terceiros.** O projeto usa apenas o que acompanha o Delphi: **VCL**, **FireDAC** (driver Firebird), `System.Net.HttpClient` e `System.JSON` (RTL).
- **Cliente do Firebird**: a `fbclient.dll` do Firebird 5.0 com a **mesma arquitetura do executável** (64 bits para a plataforma acima). Ela precisa ser encontrada pelo programa: coloque-a ao lado do executável ou informe o caminho em `VendorLib`, no `config.ini`.
- O servidor simulado (`tools\MockPortal`) usa o **Indy 10**, que acompanha o Delphi.

### Requisitos

- Delphi 13 (Community Edition) com FireDAC. A edição Community conecta ao Firebird em `localhost` ou embarcado; para os testes de concorrência use o **Firebird Server** em `localhost` (protocolo TCPIP).
- Firebird 5.0 (servidor e `fbclient.dll` com a mesma arquitetura do executável: 32 ou 64 bits).
- Para o portal real: acesso à internet e a conta de demonstração da DummyJSON (usuário `emilys`, senha `emilyspass`).
- Para o servidor simulado (seção 8): o Indy, que acompanha o Delphi.

## 2. Estrutura do projeto

```
PedidosB2B_Proj.dproj / .dpr   projeto Delphi (abrir no Delphi 13)
PedidosB2B.pas / .dfm   form principal (menu lateral e troca de telas)
src\Core       uServicos (cria e compartilha o serviço de importação)
src\Data       DataModule (conexão), uImportacaoRepository, uEstoqueRepository
src\Model      uCarrinho (pedido lido do JSON)
src\Services   uPortalClient (login, consulta, renovação de sessão), uImportacaoService (regras)
src\UI         as telas (frames): Clientes, Estoque, Importar, Histórico, consulta do pedido
tools\MockPortal   servidor simulado do portal (seção 8)
db             scripts SQL
```

## 3. Configuração

1. Crie o banco com o **script de estrutura** e carregue a **carga inicial** fornecidos pela SIG 2000. O programa não cria nem altera tabelas.
2. Copie `config.exemplo.ini` para `config.ini`, **na mesma pasta do executável**, e preencha:
   - `[Banco]`: `Database` (caminho do `.fdb` visto pelo servidor), `Usuario`, `Senha`; `VendorLib` só se a `fbclient.dll` não for encontrada sozinha.
   - `[Portal]`: `BaseUrl`, `Usuario` e `Senha`.
3. O `config.ini` contém senhas e **não deve ser versionado** (já listado no `.gitignore`). O arquivo é lido **uma vez por execução**: depois de alterá-lo, feche e abra o programa.

### Compilar e executar

1. No Delphi 13, abra o arquivo de projeto `.dproj` da raiz do repositório (`PedidosB2B_Proj.dproj`).
2. Escolha a plataforma **Windows 64 bits** (a mesma da `fbclient.dll` instalada) e a configuração **Debug**.
3. Menu **Project > Build** (a primeira compilação cria a pasta de saída, por exemplo `Win64\Debug\`).
4. Coloque na pasta do executável: o `config.ini` preenchido e, se necessário, a `fbclient.dll`.
5. Execute (**F9** na IDE ou o `.exe` gerado).

Ao abrir, o programa lê a conexão do `config.ini`. Se `Database` estiver vazio, ele avisa. Qualquer outro erro de conexão (caminho, usuário ou senha) vem da mensagem do Firebird.

### Verificar a conexão

Com o banco criado e a carga inicial aplicada, abra _Clientes_: devem aparecer os clientes da carga inicial (o cliente interno 1001 é o cliente do portal 1). Em _Estoque_, os produtos 501 a 504 com os saldos iniciais.

Os tokens do portal ficam **somente na memória**: não são gravados em arquivo, banco ou histórico.

## 4. Como usar

- **Importar Venda**: informe o número do pedido (inteiro positivo) e clique em **Importar**. O resultado aparece colorido, com a mensagem e a orientação. **Consultar pedido** abre os dados de um pedido já importado (número externo, cliente, itens, preços, valores líquidos e total).
- **Histórico de Importações**: lista todas as tentativas (filtros por status e pedido). Ao selecionar uma, o painel de baixo mostra a mensagem completa. Botões: **Tentar novamente** (tentativas com falha ou rejeição), **Consultar pedido** (tentativas `IMPORTADO` e `JA_IMPORTADO`) e **Cadastrar cliente** (rejeições por cliente ausente).
- **Clientes**: lista com nome, ID interno e código do portal; **Novo** e **Editar**. Nome obrigatório (até 100 caracteres) e código do portal inteiro positivo e único.
- **Estoque**: busca por código interno, código do portal ou descrição, mostrando físico, reservado e disponível (disponível = físico − reservado). **Ajustar estoque** registra uma entrada ou saída com motivo; **Ver movimentos** mostra produto, data e hora, tipo, quantidade, motivo e os físicos anterior e posterior.

## 5. Resultados de uma importação

Cada clique em **Importar** ou **Tentar novamente** cria uma tentativa `EM_ANDAMENTO` (já confirmada no banco) e a encerra com término, status e mensagem. Um número inválido (vazio ou zero) não cria tentativa.

| Status                 | Quando                                                    | O que a mensagem informa                                                                |
| ---------------------- | --------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `IMPORTADO`            | Venda e reservas confirmadas                              | Número externo e **ID da venda**                                                        |
| `JA_IMPORTADO`         | O número externo já está gravado                          | Número externo e **ID da venda existente**                                              |
| `NAO_ENCONTRADO`       | A consulta retornou 404                                   | O número consultado                                                                     |
| `FALHA_AUTENTICACAO`   | Login, renovação da sessão ou consulta repetida recusados | A **etapa** (`login`, `renovação da sessão`, `consulta repetida após renovar a sessão`) |
| `FALHA_API`            | Timeout, indisponibilidade ou resposta inválida           | A causa (erro de comunicação ou status HTTP) e o pedido                                 |
| `REJEITADO_CADASTRO`   | Cliente ou produto sem correspondência                    | O pedido, o tipo e o **código externo** de cada ausente                                 |
| `ESTOQUE_INSUFICIENTE` | Algum produto sem saldo disponível                        | Produto (ID, descrição, código do portal), quantidade solicitada e disponível           |
| `FALHA_GRAVACAO`       | Erro do banco                                             | A **operação** que falhou (reserva, cabeçalho, item N, confirmação)                     |

Mensagens de referência:

- Importado: `Pedido 1 importado como venda 1: 4 itens, total líquido 11510,81. Reservas confirmadas.`
- Já importado: `O pedido 1 já está gravado como venda 1. Nada foi alterado: o pedido e suas reservas foram preservados.`
- Não encontrado: `Pedido 404 não encontrado no portal (a consulta retornou 404).`
- Produto ausente: `Pedido 901 rejeitado. Produto do portal 9999 sem cadastro. Após vincular esse código a um produto no ERP e preparar seu estoque, use Tentar novamente.`
- Cliente ausente: `Pedido 902 rejeitado. Cliente do portal 9999 sem cadastro. Cadastre o cliente e use Tentar novamente.`
- Estoque: `Pedido 1 rejeitado por estoque insuficiente. Produto 501 (Vestido azul, código do portal 162): solicitado 4, disponível 3. Após ajustar o estoque, use Tentar novamente.`
- Saída recusada: `Saída recusada: quantidade solicitada 2, saldo disponível 1.`

### Reprocessamento

No histórico, o usuário seleciona **qualquer tentativa encerrada com falha ou rejeição** e aciona **Tentar novamente**. O programa cria uma **nova** tentativa para o mesmo número externo, com `TENTATIVA_ORIGEM_ID` apontando para a selecionada, e executa o fluxo completo de novo (consulta o portal, os cadastros e o saldo de todos os itens). A mensagem e o resultado da tentativa original **nunca são alterados**.

## 6. Decisões de projeto

- **A tentativa é gravada antes de qualquer outra coisa**, fora da transação da venda. Mesmo que a venda seja revertida, o histórico mantém o registro com o resultado.
- **Reserva atômica**: a conferência do saldo e o aumento de `QTD_RESERVADA` acontecem no mesmo comando `UPDATE ... WHERE (QTD_FISICA - QTD_RESERVADA) >= quantidade`. Se nenhuma linha é afetada, não há saldo. A restrição `CHECK` do banco é uma segunda barreira.
- **Soma por produto**: se o mesmo produto aparece em várias linhas do pedido, as quantidades são somadas antes de conferir o saldo.
- **Tudo ou nada**: a venda inteira (reservas, cabeçalho e itens) está em uma única transação. Qualquer falha desfaz tudo.
- **Concorrência**: a conexão usa `UpdateOptions.LockWait = True`, então uma instância que encontra a linha de estoque (ou o número do pedido) em uso **espera** a outra terminar, e o banco decide o resultado. As reservas são feitas sempre em ordem crescente de produto, para duas importações nunca se bloquearem mutuamente.
- **Duplicidade**: o programa confere se o número externo já existe antes de consultar o portal; o índice único de `PEDIDO.COD_PORTAL` garante o resultado quando duas instâncias importam o mesmo número ao mesmo tempo (a segunda termina como `JA_IMPORTADO`, e a reserva dela é desfeita).
- **Cadastros**: a importação **nunca cria** clientes ou produtos. Produtos são mantidos no ERP; clientes podem ser cadastrados na tela Clientes.
- **Estoque físico**: só muda por entrada ou saída registrada na tela Estoque (a venda só aumenta a reserva). Entrada e ajuste gravam estoque e movimento na mesma transação.
- **Dinheiro**: valores em `Currency`, com 2 casas (arredondamento meio para cima por linha); o total do pedido é a **soma dos valores líquidos das linhas** já arredondadas.
- **ID do cliente**: o script não traz gerador para `CLIENTE`; o programa atribui `MAX(ID) + 1` no próprio `INSERT`.

## 7. Conferência no banco

Consultas usadas no roteiro (execute com _Commit/Rollback_ antes, se a ferramenta mantiver uma transação aberta):

```sql
SELECT PRODUTO_ID, QTD_FISICA, QTD_RESERVADA,
       QTD_FISICA - QTD_RESERVADA AS DISPONIVEL
FROM ESTOQUE ORDER BY PRODUTO_ID;

SELECT ID, COD_PORTAL, CLIENTE_ID, TOTAL_LIQUIDO FROM PEDIDO ORDER BY ID;

SELECT PEDIDO_ID, SEQUENCIA, PRODUTO_ID, QUANTIDADE, PRECO_UNITARIO, TOTAL_LIQUIDO
FROM PEDIDO_ITEM ORDER BY PEDIDO_ID, SEQUENCIA;

SELECT ID, COD_PEDIDO_PORTAL, STATUS, TENTATIVA_ORIGEM_ID, MENSAGEM
FROM IMPORTACAO_TENTATIVA ORDER BY ID;

SELECT ID, PRODUTO_ID, DATA_HORA, TIPO, QUANTIDADE, MOTIVO,
       FISICO_ANTERIOR, FISICO_POSTERIOR
FROM MOVIMENTO_ESTOQUE ORDER BY ID;

SELECT ID, COD_PORTAL, NOME FROM CLIENTE ORDER BY ID;
```

## 8. Servidor simulado do portal

Para reproduzir respostas que a API real não produz (401, 503, clientes ou produtos ausentes, importações simultâneas), há um servidor HTTP de teste em `tools\MockPortal` (aplicação de console em Delphi com Indy). Ele escuta apenas em `127.0.0.1`, aceita qualquer usuário e senha e imita `POST /auth/login`, `POST /auth/refresh` e `GET /auth/carts/{id}`. **O sistema principal não muda**: só o `BaseUrl` do `config.ini`, e a mesma rotina de importação é exercitada.

1. Compile `tools\MockPortal\MockPortal.dpr` e execute o `MockPortal.exe` (a porta padrão é 8080; outra porta pode ser passada como argumento). O console mostra cada requisição recebida.
2. No `config.ini`, use `BaseUrl=http://127.0.0.1:8080` e reinicie o sistema. Para voltar ao portal real, use `BaseUrl=https://dummyjson.com`.

Pedidos simulados:

| Número                    | Conteúdo                                                                            | Uso                     |
| ------------------------- | ----------------------------------------------------------------------------------- | ----------------------- |
| 1                         | Cliente 1; produtos do portal 162×4, 113×3, 122×3, 138×2 (valores do pedido 1 real) | Roteiro principal, CA11 |
| 901                       | Cliente 1; produto 113×1 e produto 9999                                             | CA10a, CA10b            |
| 902                       | Cliente 9999; produto 113×1                                                         | CA10c a CA10f           |
| 911, 912                  | Cliente 1; produto 113×4 cada, com barreira                                         | CA12                    |
| 913                       | Cliente 1; produto 113×4, sem barreira                                              | CA14                    |
| 921                       | Cliente 1; produto 138×1, com barreira                                              | CA13                    |
| 951, 952, 953             | Cliente 1; produto 138×1                                                            | CA08                    |
| 503                       | Responde 503                                                                        | CA09                    |
| qualquer outro (ex.: 404) | Responde 404                                                                        | CA09                    |

**Barreira**: as respostas dos pedidos 911, 912 e 921 ficam retidas até que **duas** requisições tenham chegado (ou 15 segundos), e então são liberadas juntas, para que duas instâncias do sistema avancem ao banco ao mesmo tempo.

Comandos de controle (abra no navegador, em `http://127.0.0.1:8080`):

| Caminho                                            | Efeito                                                      |
| -------------------------------------------------- | ----------------------------------------------------------- |
| `/_mock/expirar`                                   | Invalida os tokens de acesso: a próxima consulta recebe 401 |
| `/_mock/refresh/recusar`, `/_mock/refresh/aceitar` | Recusa ou aceita a renovação da sessão                      |
| `/_mock/login/recusar`, `/_mock/login/aceitar`     | Recusa ou aceita o login                                    |
| `/_mock/reiniciar`                                 | Login e renovação voltam a ser aceitos                      |
| `/_mock/estado`                                    | Mostra a situação atual                                     |

## 9. Roteiro de aceite (CA01 a CA14)

### Preparação

- **CA01 a CA07** formam uma sequência única: parta do banco recém-criado com a carga inicial.
- **CA08 a CA14** são independentes: **restaure a carga inicial antes de cada cenário** (recrie o banco com os scripts da SIG 2000 ou use backup e restauração; abaixo).
- Produtos da carga inicial: 501 (portal 162, Vestido azul, físico 3), 502 (portal 113, Motocicleta, 10), 503 (portal 122, Smartphone iPhone 6, 10), 504 (portal 138, Bola de beisebol, 10); reservas 0. O cliente do portal 1 é o cliente interno 1001.
- Atalho para restaurar: depois de criar o banco com a carga inicial, gere um backup com o **gbak** do Firebird (feche o sistema e as ferramentas antes de restaurar):

```
gbak -b -user SYSDBA -password SENHA localhost:C:\dados\PEDIDOS.FDB C:\dados\carga_inicial.fbk
gbak -rep -user SYSDBA -password SENHA C:\dados\carga_inicial.fbk localhost:C:\dados\PEDIDOS.FDB
```

- CA01 a CA07 usam o pedido 1: pode ser o do portal real (`BaseUrl=https://dummyjson.com`) ou o simulado (mesmos valores). CA08 a CA14 usam o servidor simulado.

### Demonstração pela interface (sequência)

**CA01. Importar o pedido pela API autenticada.** _Importar Venda_, número `1`, **Importar**.
Esperado: `ESTOQUE_INSUFICIENTE`, com a mensagem identificando o produto 501 (Vestido azul, portal 162), solicitado 4, disponível 3. Conferência: `PEDIDO` e `PEDIDO_ITEM` vazios e `QTD_RESERVADA` = 0 em todos os produtos.

**CA02. Entrada de duas unidades do produto pendente.** _Estoque_, busque `501`, selecione, **Ajustar estoque**, **Entrada**, quantidade `2`, motivo (por exemplo, "Reposição"), **Confirmar ajuste**.
Esperado: físico 5 e disponível 5. **Ver movimentos**: uma linha `Entrada`, quantidade 2, o motivo, físico anterior 3 e posterior 5.

**CA03. Tentar novamente.** _Histórico de Importações_, selecione a tentativa do CA01, **Tentar novamente**.
Esperado: nova tentativa `IMPORTADO`, com a coluna **Origem** igual ao número da tentativa do CA01. Reservas: 501 = 4, 502 = 3, 503 = 3, 504 = 2; o produto 501 fica com 1 unidade disponível.

**CA04. Consultar o pedido.** _Importar Venda_, número `1`, **Consultar pedido** (ou no Histórico, selecionando a tentativa `IMPORTADO`).
Esperado: pedido (número externo) 1, cliente 1001 (portal 1), itens 501, 502, 503 e 504 com quantidades 4, 3, 3 e 2, preços 29,99, 3.999,99, 299,99 e 8,99, valores líquidos 105,41, 10.547,97, 839,76 e 17,67, e total **11.510,81**, igual à soma dos valores líquidos.

**CA05. Importar o mesmo número de novo.** _Importar Venda_, número `1`.
Esperado: `JA_IMPORTADO`. Continua existindo uma única venda, com os mesmos itens e reservas.

**CA06. Saídas no produto ajustado.** _Estoque_, produto 501, **Ajustar estoque**, **Saída** de `2`, motivo, confirmar.
Esperado: recusada (`Saída recusada: quantidade solicitada 2, saldo disponível 1.`), sem alterar o estoque e sem movimento. Depois, **Saída** de `1`: efetivada. Disponível 0, reservas preservadas e **uma** saída registrada em _Ver movimentos_.

**CA07. Fechar e reabrir.** Use **Sair** (e confirme) e abra o sistema de novo.
Esperado: o pedido (consulta), os saldos, os dois movimentos (a entrada e a saída) e as três tentativas (CA01, CA03 e CA05) continuam consultáveis.

### Falhas e concorrência (cada cenário independente)

**CA08. Busca com 401.** Use o servidor simulado.

- _Renovação aceita_: importe `951` (login e consulta ok). No navegador, `/_mock/expirar`. Importe `952`.
  Esperado: `IMPORTADO` **na mesma tentativa**. No console do servidor: `GET .../952` → 401, `POST /auth/refresh` → 200, `GET .../952` → 200 (a consulta é repetida uma vez).
- _Renovação recusada_: no navegador, `/_mock/expirar` e `/_mock/refresh/recusar`. Importe `953`.
  Esperado: `FALHA_AUTENTICACAO`, mensagem citando a etapa **renovação da sessão**. `PEDIDO`, `PEDIDO_ITEM` e as reservas permanecem vazios/inalterados. (Depois, `/_mock/refresh/aceitar` e **Tentar novamente** concluem o pedido.)

**CA09. 404 e 503.** Importe `404` e depois `503` (servidor simulado).
Esperado: `NAO_ENCONTRADO` (mensagem com o pedido 404) e `FALHA_API` (mensagem com status 503 e o pedido 503).

**CA10a. Produto ausente.** Importe `901`.
Esperado: `REJEITADO_CADASTRO` com `Pedido 901 rejeitado. Produto do portal 9999 sem cadastro. ...`. O produto 9999 continua inexistente; nenhum cabeçalho, item ou reserva é gravado, **inclusive para o produto 113 (502)**.

**CA10b. Cadastrar o produto e reprocessar.** No banco (como o ERP faria), com _Commit_ depois:

```sql
INSERT INTO PRODUTO (ID, COD_PORTAL, DESCRICAO) VALUES (509, 9999, 'Produto de teste 9999');
INSERT INTO ESTOQUE (PRODUTO_ID, QTD_FISICA, QTD_RESERVADA) VALUES (509, 10, 0);
```

No _Histórico_, selecione a tentativa do CA10a e **Tentar novamente**.
Esperado: nova tentativa `IMPORTADO` vinculada à anterior; o pedido 901 com os dois itens; reservas de 1 unidade nos produtos 502 e 509. A rejeição original continua no histórico.

**CA10c. Cliente ausente.** Em uma base com a carga inicial, importe `902`.
Esperado: `REJEITADO_CADASTRO`, mensagem com o pedido 902 e o cliente do portal 9999. No _Histórico_, ao selecionar essa tentativa, o botão **Cadastrar cliente** fica habilitado. Pedidos, itens e saldos preservados.

**CA10d. Cadastrar cliente pela rejeição.** Selecione a rejeição do CA10c e clique em **Cadastrar cliente**.
Esperado: abre _Clientes_ em modo "novo", com o **código do portal 9999 já preenchido**. Informe o nome `Distribuidora de Teste` e **Salvar**. O cliente aparece na lista com um ID interno, código do portal 9999 e o nome informado. A tentativa original continua rejeitada.

**CA10e. Código duplicado.** Em _Clientes_, **Novo**, código `9999`, outro nome, **Salvar**.
Esperado: aviso de que o código já está em uso pelo cliente "Distribuidora de Teste". Existe um único cliente com o código 9999, com o nome original.

**CA10f. Reprocessar a rejeição.** No _Histórico_, selecione a rejeição do CA10c e **Tentar novamente** (mesma resposta simulada).
Esperado: nova tentativa `IMPORTADO`, com **Origem** na rejeição. `PEDIDO.CLIENTE_ID` é o ID interno do cliente criado no CA10d, e 1 unidade do produto 502 fica reservada.

**CA11. Falha de banco no segundo item.** Feche o sistema e, no banco, crie uma regra que faça a gravação do segundo item falhar (com _Commit_):

```sql
ALTER TABLE PEDIDO_ITEM ADD CONSTRAINT CK_TESTE_CA11 CHECK (SEQUENCIA < 2);
UPDATE ESTOQUE SET QTD_FISICA = 10 WHERE PRODUTO_ID = 501;  -- saldo suficiente para o pedido 1
```

Abra o sistema e importe `1`.
Esperado: `FALHA_GRAVACAO`, mensagem citando a etapa **gravação do item 2 do pedido**. `PEDIDO`, `PEDIDO_ITEM` e as reservas permanecem vazios/inalterados (rollback de tudo), e a tentativa continua consultável no histórico. Depois, **remova a regra**: `ALTER TABLE PEDIDO_ITEM DROP CONSTRAINT CK_TESTE_CA11;` (com o sistema fechado).

**CA12. Duas instâncias, 4 unidades cada, 5 disponíveis.** Preparação (com _Commit_): `UPDATE ESTOQUE SET QTD_FISICA = 5 WHERE PRODUTO_ID = 502;`. Abra **duas instâncias** do executável (duas vezes, a partir do Explorador de Arquivos), ambas com o servidor simulado. Na instância A, importe `911`; em até 15 segundos, na instância B, importe `912`.
Esperado: uma venda `IMPORTADO` e a outra `ESTOQUE_INSUFICIENTE`. Produto 502 com **4 reservadas** e 1 disponível; uma única venda gravada.

**CA13. Duas instâncias, o mesmo número.** Com a carga inicial. Nas duas instâncias, importe `921` (a segunda em até 15 segundos).
Esperado: uma tentativa `IMPORTADO` e outra `JA_IMPORTADO`. Uma única venda e **uma única** reserva (1 unidade do produto 504).

**CA14. Saída com o saldo alterado por outra instância.** Preparação: `UPDATE ESTOQUE SET QTD_FISICA = 5 WHERE PRODUTO_ID = 502;`. Na instância A, em _Estoque_, selecione o produto 502 e abra **Ajustar estoque** > **Saída** (a tela mostra disponível 5), **sem confirmar**. Na instância B, importe `913` (reserva 4). Na instância A, informe quantidade `2` e motivo e **Confirmar ajuste**.
Esperado: saída **recusada** com `Saída recusada: quantidade solicitada 2, saldo disponível 1.`, usando o disponível **atual**; a reserva de 4 é preservada e nenhum movimento é gravado.

## 10. Como a solução protege os dados

### Saldo sob concorrência

A reserva **não** lê o saldo, compara no programa e grava depois (o que permitiria que duas instâncias reservassem o mesmo estoque). Ela é um único comando no banco:

```sql
UPDATE ESTOQUE SET QTD_RESERVADA = QTD_RESERVADA + :QTD
WHERE PRODUTO_ID = :PRODUTO AND (QTD_FISICA - QTD_RESERVADA) >= :QTD
```

A conferência do saldo e a reserva acontecem juntas; se nenhuma linha é afetada, não havia saldo e o pedido é rejeitado. Quando duas instâncias disputam o mesmo produto, o Firebird serializa as alterações da linha: com `UpdateOptions.LockWait = True`, a segunda **espera** a primeira concluir e a condição é avaliada sobre o valor já confirmado. A restrição `CHECK` da tabela (`QTD_RESERVADA` entre zero e `QTD_FISICA`) é uma segunda barreira, e as reservas de um pedido são feitas sempre em ordem crescente de produto, o que impede que duas importações fiquem esperando uma pela outra. A saída de estoque usa a mesma regra: considera o **disponível no momento da gravação**, e não o número exibido na tela (CA12 e CA14).

### Pedidos duplicados

O programa confere se o número externo já existe antes de consultar o portal (`JA_IMPORTADO`). Para o caso em que duas instâncias importam o mesmo número ao mesmo tempo, a garantia é o **índice único** de `PEDIDO.COD_PORTAL`: a segunda inserção espera a primeira e, quando esta confirma, recebe a violação da unicidade. A transação da segunda é então desfeita por inteiro (inclusive a reserva dela) e a tentativa termina como `JA_IMPORTADO`, com o ID da venda existente. Assim, há sempre uma única venda e uma única reserva (CA13).

### Histórico preservado após um rollback

A tentativa é gravada e **confirmada antes** de a transação da venda começar. A transação da venda (reservas, cabeçalho e itens) é separada e é a única que pode ser desfeita. O resultado da tentativa (status, término e mensagem) é gravado **depois**, em uma operação própria, fora dessa transação. Por isso, mesmo quando a venda é revertida por estoque insuficiente ou por falha do banco, a tentativa permanece com seu resultado (CA11). Ao reprocessar, a tentativa original nunca é alterada: o programa cria uma nova, ligada à anterior por `TENTATIVA_ORIGEM_ID`. Se o programa for encerrado no meio de uma importação, a tentativa fica visível como `EM_ANDAMENTO`.

## 11. Limitações conhecidas

- A importação roda na thread da interface: durante a consulta ao portal a janela fica ocupada (cursor de ampulheta).
- O `config.ini` é lido uma vez por execução.
- O ID do cliente (`MAX(ID) + 1`) poderia colidir se dois cadastros ocorressem no mesmo instante; nesse caso o banco recusa um deles e basta salvar de novo.
- O cadastro de produtos é mantido no ERP e não há tela para ele neste sistema.
