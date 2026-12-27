# Abandoned Store

*Some things should stay closed.*

Simulador cooperativo de supermercado que vira terror conforme as noites avançam. Roblox, primeira pessoa, até 4 jogadores.

O andamento por etapa está em [docs/PROGRESSO.md](docs/PROGRESSO.md).

> **Uso de inteligência artificial:** este projeto foi desenvolvido com ajuda de IA, usada no código, no mapa, nos testes e na documentação. A ideia, as decisões e os testes jogando são de Vinicius.

## Jogar no Studio

1. Monte o arquivo do jogo, se `build/AbandonedStore.rbxl` não existir ou estiver desatualizado:

   ```powershell
   .tools\rojo\rojo.exe build default.project.json -o build\AbandonedStore.rbxl
   ```

2. Abra o atalho **Abandoned Store** da Área de Trabalho e aperte **F5**. Ele roda `tools/open-game.ps1`, que procura o Studio instalado e abre `build/AbandonedStore.rbxl`. Sem o atalho, abra esse arquivo pelo Studio.

| Ação | PC | Controle | Toque |
|---|---|---|---|
| Andar | WASD ou setas | Analógico | Analógico virtual |
| Olhar | Mouse | Analógico direito | Arrastar na tela |
| Correr | Shift | L3 | Botão CORRER |
| Lista completa de tarefas | Tab | R3 | Tocar na tarefa |
| Opções (volumes, sombras e luzes piscando) | M | Direcional para cima | Botão Opções |
| Diário (documentos e senha) | J | Direcional para baixo | Botão Diário |
| Lanterna, depois de comprada | F | Direcional para a esquerda | Botão Lanterna |
| Rádio de pilha, depois de comprado | G | Direcional para a direita | Botão Rádio de pilha |
| Trocar de câmera / sair | A e D / W ou S | LB e RB / B | Botões na tela |
| Interagir / fechar tela | E (segurar para limpar) | X | Tocar no aviso / botão Fechar |
| Recusar um cliente no caixa | Segurar R | Segurar Y | Segurar o aviso Recusar |

Para testar: a tecla **P** (ou `/repor` no chat) enche todas as prateleiras. Só funciona no Studio e para o dono da experiência; a tecla e o comando ficam em `src/shared/Configs/AdminConfig.luau`.

Para ver todos os jumpscares, um atrás do outro, monte e abra `build/AbandonedStoreSustos.rbxl`. Estraga a surpresa: jogue uma noite antes.

```powershell
.tools\lune\lune.exe run tools/build-variant sustos
```

Para ver o terror avançado sem jogar três noites antes, monte e abra `build/AbandonedStoreNoite4.rbxl`:

```powershell
.tools\lune\lune.exe run tools/build-variant night4
```

### Por acesso remoto (AnyDesk e parecidos)

A câmera normal não gira com o mouse, porque o acesso remoto só envia a posição do cursor. Use a cópia feita para isso: monte o jogo, rode o comando abaixo, abra `build/AbandonedStoreRemoto.rbxl` e aperte F5.

```powershell
.tools\lune\lune.exe run tools/build-variant remote
```

Mover o cursor gira a câmera, e encostá-lo na borda da tela continua girando. A sensibilidade fica no começo de `tools/remote/RemoteLook.client.luau`. **Não publique essa cópia.**

### Onde editar

O código-fonte é a pasta `src`. **Alterações feitas nos scripts dentro do Studio se perdem** na próxima montagem.

## Estrutura

| Pasta | No jogo | Conteúdo |
|---|---|---|
| `src/shared/Configs` | ReplicatedStorage/Configs | Valores ajustáveis, textos e documentos |
| `src/shared/Modules` | ReplicatedStorage/Modules | Módulos usados pelos dois lados |
| `src/server` | ServerScriptService | `ServerMain`, `Services`, `GameManager`, `Data` (regras puras) e `AI` (clientes) |
| `src/client` | StarterPlayerScripts/ClientController | `Controllers` e `UI` |
| `assets/maps` | Workspace/Map | Mapa do Green Market |
| `tools` | – | Gerador do mapa, montagem e verificação |
| `tests` | – | Testes |

### Como as partes se comunicam

- **Inicialização:** `ServerMain` e `ClientController` listam os módulos. `Lifecycle` roda todos os `Init` e depois os `Start`.
- **Estado para o HUD:** o servidor escreve atributos em `ReplicatedStorage.SessionState` e no `Player`. Eles replicam sozinhos, inclusive para quem entra depois.
- **Interações:** um objeto com a tag `Interactable` e o atributo `InteractionType` recebe um prompt do `InteractionService`, que valida vida, distância e frequência antes de chamar o serviço responsável.
- **Quatro RemoteEvents vão do cliente para o servidor:** `ShopRequest` (comprar), `InvestigationRequest` (a senha digitada), `CameraRequest` (a câmera que se está vendo) e `EquipmentRequest` (usar um equipamento). Quem os recebe confere tipo, distância, frequência, posse e saldo. Os outros só descem.
- **Salvamento:** o `PlayerDataService` lê os atributos do jogador para gravar e os preenche ao entrar. O formato e a conferência estão em `PlayerProfile`. Para salvar algo novo, acrescente o campo lá e em `capture` e `apply`.
- **Noites especiais:** `NightPlan` diz o que cada noite tem, a partir de `Story`, igual no servidor e nos clientes. O `RuleService` cuida das regras, o `CorridorService` do corredor 7 e o `StoryService` dos finais.
- **Pistas:** o `InvestigationService` sorteia a senha da sala lacrada a cada servidor e esconde os quatro papéis em pontos com a tag `ScrapSpot`. Os clientes só recebem os números já achados.
- **Linha de visão dos prompts:** é conferida no cliente pelo `PromptSightController`, porque a do Roblox também é bloqueada por pessoas.
- **Terror:** o `HorrorDirector` calcula a tensão e sorteia um acontecimento; cada um é uma função nos módulos de `src/server/Horror`. Os que têm `Trigger` respondem ao jogador (abrir porta, abastecer, receber pedido). Só há um susto (`Major`) por vez. Para criar outro, acrescente a função e a linha em `HorrorEvents`.
- **Caçada:** o `HuntService` decide quando, o `HunterBrain` (só regras) decide o estado e o `Hunter` age, com os sentidos de `HunterSenses` e as pernas de `HunterMotion`. O `CreatureController` de cada cliente suaviza e anima.
- **Sobrevivência:** o `SurvivalService` é dono do atributo `State` do jogador (`Active`, `Downed` ou `Dead`); quem não está `Active` não interage com nada.
- **Noite:** o `NightService` conduz as fases e avisa os outros serviços por `PhaseChanged`.
- **Tarefas:** quem faz o trabalho acontecer (reposição, caixa, limpeza) chama `TaskService.Report`. O `RewardService` calcula e paga no fim da noite.
- **Estoque:** só o `ProductService` mexe no `StockLedger`, que move unidades entre depósito, mão, prateleira, cliente e vendido. Só entra unidade por entrega e só sai por venda ou vencimento. Ele publica as quantidades em atributos, e cada cliente desenha os itens na própria máquina.

### Adicionar ou mudar um produto

Preço, estoque, capacidade, aparência e cor da caixa ficam em `src/shared/Configs/Products.luau`. Um produto novo também precisa de uma prateleira e de uma pilha no mapa (`tools/map/GreenMarket.luau`); `tools/check.sh` acusa se faltar. O ritmo dos clientes fica em `CustomerConfig.luau`.

### Ajustar o equilíbrio

| O que mudar | Arquivo em `src/shared/Configs` |
|---|---|
| Duração das fases e relógio | `NightConfig.luau` |
| Tarefas, metas e recompensas | `Tasks.luau` |
| Pagamento no fim da noite e preço dos pedidos | `EconomyConfig.luau` |
| Melhorias, preços e efeitos | `Upgrades.luau` |
| Equipamentos, preços, bateria e o que os libera | `Equipment.luau` |
| Textos dos documentos e a noite em que cada um aparece | `Documents.luau` |
| Bagunças e ritmo em que surgem | `Messes.luau` |
| Tensão por noite, intervalo entre sustos e luz de cada fase | `HorrorConfig.luau` |
| Quais acontecimentos existem e quando podem ocorrer | `HorrorEvents.luau` |
| Quantas luzes fazem sombra e até onde | `ShadowConfig.luau` |
| Volume e alcance de cada som | `Sounds.luau` |
| Forma de cada produto | `ProductShapes.luau` |
| Chance de o cliente vir de carro | `CustomerConfig.luau` |
| Posto: frequência, quem precisa de ajuda, tempo e valores | `FuelConfig.luau` |
| Caçada: quando, velocidade, visão, audição e tempos | `HuntConfig.luau` |
| Queda, resgate, segunda chance e armários | `SurvivalConfig.luau` |
| Corpos dos clientes e chance de visita rara | `CustomerBodies.luau` |
| Aparência dos monstros | `src/server/Data/CreatureLooks.luau` |
| O Vigia do lado de fora | `OutsideConfig.luau` |
| Clientes que não são gente: quantos, sinais, prêmio, multa e a volta | `ImpostorConfig.luau` |
| O som que avisa de cada criatura | `OmenConfig.luau` |
| Capítulos, título e regra de cada noite, e os finais | `Story.luau` |
| Valores das noites com regra | `RulesConfig.luau` |
| Corredor 7 e a Fila | `CorridorConfig.luau` |
| Caixas carregadas por vez | `GameConfig.luau` (a posição de cada uma nas mãos está em `InventoryService`) |

### Criar um novo tipo de interação

1. Adicione o tipo em `InteractionConfig.Types`.
2. No `Init` de um serviço, chame `InteractionService.RegisterHandler`.
3. No mapa, marque o objeto com a tag e os atributos.

## Mapa

`tools/map` gera `assets/maps/GreenMarket.rbxm` e os modelos de bagunças, criaturas e carros em `assets`. A planta e as medidas da loja estão em `tools/map/GreenMarket.luau`:

```powershell
.tools\lune\lune.exe run tools/build-map
```

Para passar a editar o mapa à mão, abra-o no Studio, salve o modelo `GreenMarket` por cima desse arquivo e **não rode mais o gerador**, porque ele sobrescreve tudo.

## Testes

No Git Bash, na raiz do projeto:

```bash
bash tools/check.sh
```

Monta o jogo, checa tipos e roda os testes de unidade e os do arquivo montado (contratos entre mapa e código e circulação a pé até cada sala).

Para testar dentro do jogo, rode depois um dos comandos abaixo. Ele abre o Studio, joga sozinho, fecha e mostra o relatório. Não precisa de cliques, mas as janelas do Studio aparecem na tela.

```powershell
.\tools\studio-test.ps1 stage1
```

```powershell
.\tools\studio-test.ps1 stage2
```

```powershell
.\tools\studio-test.ps1 stage3
```

```powershell
.\tools\studio-test.ps1 stage5 -TimeoutSeconds 900
```

```powershell
.\tools\studio-test.ps1 stage6 -TimeoutSeconds 500
```

```powershell
.\tools\studio-test.ps1 stage7
```

```powershell
.\tools\studio-test.ps1 stage8
```

O Vigia do lado de fora e o gerador:

```powershell
.\tools\studio-test.ps1 outside
.\tools\studio-test.ps1 impostor
```

Para experimentar a caçada sem jogar uma noite inteira, gere `build/AbandonedStoreCacada.rbxl`, em que ela começa em menos de 1 minuto:

```powershell
.tools\lune\lune.exe run tools/build-variant hunt
```

Uma noite inteira, sem mudar nada no jogo, com um jogador automático trabalhando. Mostra quantos sustos ele sentiu e o maior intervalo entre eles; `-Players` é o número da noite:

```powershell
.\tools\studio-test.ps1 night -Players 1 -TimeoutSeconds 700
```

Com vários jogadores de verdade, cada um em sua janela (3 já pesam em um PC com 8 GB de memória):

```powershell
.\tools\studio-test.ps1 multi -Players 2
```

Se o PowerShell recusar o script, rode-o com `powershell -ExecutionPolicy RemoteSigned -File` na frente. Para jogar você mesmo com mais de um personagem, use a aba **Teste** do Studio, opção de servidor e clientes.

## Ferramentas

Ficam em `.tools`, fora do Git. Em outro computador, baixe e extraia:

| Pasta | Origem | Versão |
|---|---|---|
| `.tools/rojo` | github.com/rojo-rbx/rojo | 7.8.0 |
| `.tools/lune` | github.com/lune-org/lune | 0.11.2 |
| `.tools/luau-lsp` | github.com/JohnnyMorganz/luau-lsp | 1.71.0 |
| `.tools/types/globalTypes.d.luau` | `scripts/` do repositório do luau-lsp | – |

## Salvamento

Só funciona com o jogo publicado. Sem isso, o Output avisa uma vez e o progresso vale até o servidor fechar.

1. No Studio, abra `build/AbandonedStore.rbxl` e use *Arquivo > Publicar no Roblox como…*. Deixe a experiência **privada** enquanto testa.
2. Em *Arquivo > Configurações da experiência > Segurança*, ligue **Permitir acesso do Studio aos serviços de API**. Serve só para testar o salvamento pelo Studio; no jogo publicado ele funciona sem isso.
3. Jogue pelo site ou pelo aplicativo do Roblox, compre algo, saia e volte.

O atalho da Área de Trabalho abre o arquivo local, que não é o publicado: nele o progresso não é salvo. Depois de cada mudança no jogo, publique de novo por cima da mesma experiência.

São salvos: dinheiro, melhorias e equipamentos do jogador, documentos lidos, melhor noite e a loja (noite, caixa e melhorias da equipe). A loja de um servidor novo é a do primeiro que entra.

## Antes de publicar

Em *Configurações da experiência*, defina o tamanho do servidor como **4**. Enquanto for maior, o `GameService` avisa no Output e recusa o 5º jogador.

## Créditos

Os modelos 3D dos monstros são de outros autores, do Sketchfab, com licença [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), e foram adaptados para o jogo (menos faces, uma textura só e outro esqueleto). A lista, com autores e links, está em [docs/MONSTROS.md](docs/MONSTROS.md).
