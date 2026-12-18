# Progresso

| Etapa | Situação |
|---|---|
| 1. Fundação | Implementada e testada com 1 jogador; faltam as conferências manuais abaixo |
| 2. Simulador | Próxima |
| 3 a 9 | Não iniciadas |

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
| Por teclado: andar, correr, gastar e recuperar fôlego, abrir porta, abrir e fechar documento com E | Funcionou |

### Falta conferir à mão

- [ ] Botão **Fechar** do documento com o mouse. A automação não consegue mover o mouse dentro do Play.
- [ ] Olhar ao redor com o mouse. **Relatado em 18/12/2026: a câmera só gira pelas setas.** Um mapa vazio, sem código do projeto, teve o mesmo sintoma com mouse simulado (nenhum evento `MouseMovement`). Suspeita: acesso remoto (AnyDesk), ainda não confirmada. Falta testar com o mouse ligado ao PC.
- [ ] Toque e controle (emulador de dispositivos do Studio).
- [ ] Dois ou mais jogadores ao mesmo tempo. O teste completo de multiplayer é da Etapa 4.

### Problemas encontrados e resolvidos

| Problema | Causa | Solução |
|---|---|---|
| HUD e controles não iniciavam | O Roblox copia os itens de StarterPlayerScripts um a um | Módulos viraram filhos do `ClientController` |
| Avisos de "Infinite yield" | StarterGui só é copiado quando o personagem nasce | O cliente espera o personagem |
| Placas em branco atrás das portas | `Material.Glass` esconde textos e transparências | Vidro em plástico transparente |
| Teto e paredes pretos | `SurfaceLight` só ilumina para baixo | `PointLight` abaixo da luminária |

### Decisões

- **Interativos dentro do mapa**, e não em uma pasta `Workspace/Interactables`: ao trocar de supermercado, tudo vai junto. O código os encontra por tag.
- **Pastas e telas ainda sem uso não foram criadas** (InventoryUI, ShopUI, MenuUI, NPCSpawns, CreatureSpawns, EventLocations). Entram com os sistemas que as usam.
- **Relógio, dinheiro e tarefas são valores iniciais fixos** até as Etapas 3 e 5.
- **Prateleiras vazias:** os produtos são da Etapa 2.
- **Sem áudio ainda:** é da Etapa 5 e exige assets com procedência verificada.
