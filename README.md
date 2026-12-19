# Abandoned Store

*Some things should stay closed.*

Simulador cooperativo de supermercado que vira terror conforme as noites avançam. Roblox, primeira pessoa, até 6 jogadores.

O andamento por etapa está em [docs/PROGRESSO.md](docs/PROGRESSO.md).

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
| Interagir / fechar documento | E | X | Tocar no aviso / botão Fechar |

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
- **Nenhum RemoteEvent vai do cliente para o servidor.** `Notify` e `ShowDocument` só descem.

- **Estoque:** só o `ProductService` mexe no `StockLedger`, que move unidades entre depósito, mão, prateleira, cliente e vendido, sem criar nem perder nenhuma. Ele publica as quantidades em atributos, e cada cliente desenha os itens na própria máquina.

### Adicionar ou mudar um produto

Preço, estoque, capacidade e aparência ficam em `src/shared/Configs/Products.luau`. Um produto novo também precisa de uma prateleira e de uma pilha no mapa (`tools/map/GreenMarket.luau`); `tools/check.sh` acusa se faltar. O ritmo dos clientes fica em `CustomerConfig.luau`.

### Criar um novo tipo de interação

1. Adicione o tipo em `InteractionConfig.Types`.
2. No `Init` de um serviço, chame `InteractionService.RegisterHandler`.
3. No mapa, marque o objeto com a tag e os atributos.

## Mapa

`tools/map` gera `assets/maps/GreenMarket.rbxm`:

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

Para testar dentro do jogo, rode depois um dos comandos abaixo, abra o arquivo gerado em `build` e aperte F5. O relatório sai no Output com o prefixo `[TESTE]`.

```powershell
.tools\lune\lune.exe run tools/build-variant stage1
```

```powershell
.tools\lune\lune.exe run tools/build-variant stage2
```

## Ferramentas

Ficam em `.tools`, fora do Git. Em outro computador, baixe e extraia:

| Pasta | Origem | Versão |
|---|---|---|
| `.tools/rojo` | github.com/rojo-rbx/rojo | 7.8.0 |
| `.tools/lune` | github.com/lune-org/lune | 0.11.2 |
| `.tools/luau-lsp` | github.com/JohnnyMorganz/luau-lsp | 1.71.0 |
| `.tools/types/globalTypes.d.luau` | `scripts/` do repositório do luau-lsp | – |

## Antes de publicar

Em *Configurações da experiência*, defina o tamanho do servidor como **6**. Enquanto for maior, o `GameService` avisa no Output e recusa o 7º jogador.
