# Progresso

| Etapa | Situação |
|---|---|
| 1. Fundação | Implementada e testada com 1 jogador; faltam as conferências manuais abaixo |
| 2. Simulador | Implementada e testada com 1 jogador |
| 3. Economia e tarefas | Próxima |
| 4 a 9 | Não iniciadas |

## Etapa 1: Fundação

### Pronto

- Estrutura modular com serviços no servidor e controladores no cliente.
- Primeira pessoa, balanço de câmera (desligado quando o sistema pede menos movimento) e campo de visão na corrida.
- Caminhada, corrida e fôlego.
- Interações validadas no servidor: 10 portas, 9 interruptores e 3 documentos.
- HUD com noite, horário, dinheiros, tarefas, mira, fôlego e avisos; leitor de documentos.
- Green Market com todas as áreas da seção 6.1. A sala lacrada ocupa o lugar das áreas secretas.

### Testes de 18/12/2026

| Teste | Resultado |
|---|---|
| Tipos e lint | Sem apontamentos |
| Unidade | 9 de 9 |
| Arquivo montado | 8 de 8 |
| Dentro do jogo, no Studio | 27 de 27 |
| Desempenho no Studio (Intel UHD, janela pequena) | 57 FPS em média, pior quadro 34,5 ms |
| Por teclado: andar (WASD e setas, inclusive diagonal), correr, gastar e recuperar fôlego, abrir porta, abrir e fechar documento com E | Funcionou |

### Falta conferir à mão

- [ ] Olhar ao redor e clicar em **Fechar** no arquivo principal, com o mouse ligado ao PC. Por acesso remoto isso não funciona (ver abaixo).
- [ ] Toque e controle (emulador de dispositivos do Studio).
- [ ] Dois ou mais jogadores ao mesmo tempo. O teste completo de multiplayer é da Etapa 4.

### Problemas encontrados e resolvidos

| Problema | Causa | Solução |
|---|---|---|
| HUD e controles não iniciavam | O Roblox copia os itens de StarterPlayerScripts um a um | Módulos viraram filhos do `ClientController` |
| Avisos de "Infinite yield" | StarterGui só é copiado quando o personagem nasce | O cliente espera o personagem |
| Placas em branco atrás das portas | `Material.Glass` esconde textos e transparências | Vidro em plástico transparente |
| Mouse não girava a câmera por AnyDesk | A câmera travada lê o deslocamento do mouse, e o acesso remoto só envia a posição. Um mapa vazio tem o mesmo sintoma | Cópia `AbandonedStoreRemoto` com câmera própria; o jogo principal não mudou |
| Setas laterais não andavam | No controle padrão do Roblox elas giram a câmera | O `MovementController` as captura e soma ao movimento |
| Teto e paredes pretos | `SurfaceLight` só ilumina para baixo | `PointLight` abaixo da luminária |

### Decisões

- **Interativos dentro do mapa**, e não em uma pasta `Workspace/Interactables`: ao trocar de supermercado, tudo vai junto. O código os encontra por tag.
- **Pastas e telas ainda sem uso não foram criadas** (InventoryUI, ShopUI, MenuUI, NPCSpawns, CreatureSpawns, EventLocations). Entram com os sistemas que as usam.
- **Relógio, dinheiro e tarefas são valores iniciais fixos** até as Etapas 3 e 5.
- **Sem áudio ainda:** é da Etapa 5 e exige assets com procedência verificada.

## Etapa 2: Simulador

### Pronto

- **Produtos:** 15, com preço, estoque, capacidade e aparência em um só arquivo.
- **Reposição:** pegar a caixa na pilha do depósito, levar à prateleira certa, devolver o que sobrar.
- **Clientes:** chegam pela calçada, abrem a porta, escolhem de 1 a 4 produtos, fazem fila, pagam e vão embora. Quem espera demais desiste, e os produtos voltam ao estoque.
- **Caixa:** registro item por item, cobrança no fim e dinheiro da equipe. Abre um caixa para cada dois jogadores.

### Testes de 18/12/2026

| Teste | Resultado |
|---|---|
| Unidade, incluindo 5000 operações aleatórias de estoque | 16 de 16 |
| Arquivo montado | 9 de 9 |
| Dentro do jogo, Etapa 1 (regressão) | 27 de 27 |
| Dentro do jogo, Etapa 2 | 12 de 12 |
| Estresse de 160 s, até 8 clientes e muitas desistências | 1008 de 1008 unidades, dinheiro igual às vendas, nenhum cliente preso |
| Desempenho no Studio com 3 clientes | 44 FPS em média, pior quadro 44,9 ms |

### Falta conferir

- [ ] Dois ou mais jogadores repondo e atendendo ao mesmo tempo (Etapa 4).
- [ ] Toque e controle.

### Decisões

- **Clientes com corpo padrão do Roblox** e cores sorteadas, sem roupas de terceiros. Trocar a aparência depois só mexe em `CustomerRigs`.
- **Clientes atravessam portas, jogadores e uns aos outros**, para ninguém prender um cliente nem travar a fila.
- **Cliente que não consegue chegar andando é reposicionado** depois de três tentativas, com aviso no Output. Não aconteceu nos testes.
- **O depósito não é reabastecido.** A entrega de mercadorias depende da economia (Etapa 3).
- **Limpeza (seção 6.5)** não está na Etapa 2 do roteiro; entra com as tarefas, na Etapa 3.
