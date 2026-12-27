# Progresso

| Etapa | Situação |
|---|---|
| 1. Fundação | Implementada e testada com 1 jogador; faltam as conferências manuais abaixo |
| 2. Simulador | Aprovada em 19/12/2026 |
| 3. Economia e tarefas | Aprovada em 19/12/2026, com ajustes |
| 4. Multiplayer | Aprovada em 19/12/2026 |
| 5. Terror | Refeita em 19/12/2026 depois da primeira partida; aguarda nova conferência |
| 6. Criaturas | Implementada e testada com 1 e 2 jogadores; falta a conferência manual no fim do documento |
| 7. Investigação, equipamento e salvamento | Implementada e testada com 1 jogador; o salvamento de verdade depende de publicar o jogo |
| 8. Conteúdo adicional | Implementada e testada com 1 jogador; os outros três supermercados ficaram de fora |
| 9 | Não iniciada |

## Pedidos para mais adiante

- **Gráficos** no estilo de *Shift At Midnight* e *Corner Shop: NightShift*: a primeira passada entrou junto com a Etapa 5. Ainda podem melhorar os clientes (corpo padrão do Roblox), os cartazes e as embalagens, que não têm imagens.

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

- [x] Olhar ao redor no arquivo principal, com o mouse ligado ao PC (conferido pelo usuário em 19/12/2026).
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
- **O depósito não era reabastecido** nesta etapa. As entregas e a limpeza (seção 6.5) entraram na Etapa 3.

## Etapa 3: Economia e tarefas

### Pronto

- **Até 3 caixas por vez** (pedido do usuário), de produtos iguais ou diferentes. As sobras vão para o ponto **Devolução**, no depósito.
- **Noite de 12 minutos:** preparação, expediente e encerramento, com relógio das 22h às 6h. Clientes só chegam no expediente. Depois vêm os resultados e a noite seguinte.
- **Tarefas:** 3 individuais sorteadas e 5 da equipe, com metas conforme o número de jogadores e progresso na tela.
- **Limpeza:** manchas, lixo, caixas vazias, carrinhos, equipamentos e produtos vencidos.
- **Pagamento no fim da noite:** participação, tarefas, sobrevivência e desempenho. Quem fez menos de 3 trabalhos não recebe participação nem bônus da equipe.
- **Computador do depósito:** pedidos de mercadoria e 4 melhorias da loja com o caixa da equipe; 3 melhorias pessoais com o dinheiro do jogador.

### Testes de 19/12/2026

| Teste | Resultado |
|---|---|
| Unidade | 27 de 27 |
| Arquivo montado | 10 de 10 |
| Dentro do jogo, Etapa 1 (regressão) | 27 de 27 |
| Dentro do jogo, Etapa 2 (regressão, com 3 caixas) | 12 de 12 |
| Dentro do jogo, Etapa 3: uma noite inteira encurtada e o começo da seguinte | 15 de 15 |
| Por teclado: fechar a tela de resultados com E | Funcionou |
| Desempenho com 3 clientes, com Chrome e outras janelas do Studio abertas | 34 FPS; a versão da Etapa 2, medida nas mesmas condições, fez 30 |

### Falta conferir à mão

- [ ] Clicar nos botões do computador, das abas e em **Fechar**. O Studio não aceita mouse simulado durante o jogo.
- [ ] Ritmo e preços em uma noite de 12 minutos de verdade.
- [ ] Toque, controle e dois ou mais jogadores.

### Problemas encontrados e resolvidos

| Problema | Causa | Solução |
|---|---|---|
| Interações paravam de funcionar | `GetTagged` também devolve os modelos guardados em ServerStorage | O `InteractionService` só vincula o que está no Workspace |
| Bagunças afundadas no piso | O `WorldPivot` não é salvo no arquivo do modelo | Cada modelo tem uma peça invisível na origem como pivô |
| Produtos vencidos sem interação | A etiqueta tapava a visão até o ponto de interação | As peças da sujeira têm `CanQuery` desligado |

### Decisões

- **Metas maiores que as dos exemplos** (repor 30, e não 10): uma caixa tem 12 unidades, e uma só viagem concluiria a tarefa.
- **O dinheiro e as melhorias pessoais valem durante a sessão.** O salvamento é da Etapa 7.
- **Uniformes, cosméticos e expansão de áreas** não estão nesta etapa do roteiro e não foram feitos.
- **A redução da iluminação no encerramento** é da Etapa 5, com o terror.

## Etapa 4: Multiplayer

### Ajustes pedidos depois da Etapa 3

- **Velocidade:** andar passou de 10 para 15 studs por segundo, e correr, de 17 para 23.
- **Clientes presos na placa "Aberto 24 horas":** a placa saiu do caminho e foi para a parede de fora, e o cliente não corta mais as quinas. Medido com a loja cheia: 162 lentidões antes, quase todas em volta da placa; 10 depois, nenhuma ali.
- **Resultados:** 10 segundos na tela.
- **Caixas com uma cor por produto**, igual na pilha, nas mãos, no painel e na etiqueta da prateleira.
- **Toques rápidos no caixa:** o jogo ignorou 6 em uma noite do usuário. O intervalo mínimo caiu de 0,2 para 0,1 s; falta confirmar jogando.

### Pronto

- Lista da equipe com o que cada um está fazendo, avisos de entrada e saída e de quem gastou o caixa da equipe.
- Colegas aparecem com os braços erguidos quando carregam caixas.
- A meta da equipe cresce com quem chega na preparação e diminui quando alguém sai.
- Quem cai e volta ao mesmo servidor recupera dinheiro, melhorias e tarefas da noite.
- Jogadores não se trancam em portas e corredores, e ninguém esconde a interação de ninguém.
- O servidor confere por quanto tempo a tecla foi segurada.

### Testes de 19/12/2026

| Teste | Resultado |
|---|---|
| Unidade | 30 de 30 |
| Arquivo montado | 10 de 10 |
| Dentro do jogo, Etapas 1, 2 e 3 (regressão) | 27 de 27, 12 de 12 e 15 de 15 |
| Dentro do jogo, com 2 e com 3 jogadores em clientes separados | 11 de 11 nos dois |
| Desempenho com 1 jogador | 40 a 48 FPS |

O teste com vários jogadores faz todos disputarem a mesma pilha, prateleira, sujeira, compra e caixa no mesmo instante, depois trabalharem livremente por 60 s, e confere estoque, dinheiro, tarefas e o que cada cliente enxerga.

### Falta conferir

- [ ] De 4 a 6 jogadores. O PC de desenvolvimento, com 8 GB de memória, não abre tantos clientes; precisa de amigos em um servidor publicado.
- [ ] Atraso de internet real. Os testes rodam todos no mesmo PC.
- [ ] Cair e voltar dentro do jogo. A regra foi testada só fora dele.
- [ ] Toque e controle.

### Problemas encontrados e resolvidos

| Problema | Causa | Solução |
|---|---|---|
| O aviso de **E** sumia com um colega ou cliente por perto | A linha de visão do Roblox é bloqueada por pessoas | O `PromptSightController` confere a visão ignorando personagens |
| Meta da equipe calculada para uma pessoa | A noite começa com o primeiro jogador, e os outros entram depois | As metas são recalculadas durante a preparação |

### Decisões

- **Cada servidor é uma loja**, sem lobby nem escolha de equipe, como pede a seção 3.2 para a primeira versão.
- **Sem funções fixas:** qualquer um faz qualquer tarefa; a lista só mostra a atividade.

## Etapa 5: Terror

> Esta seção descreve a primeira versão. O mapa, o ritmo e a progressão dos sustos mudaram: veja a revisão no fim do documento.

### Pronto

- **HorrorDirector:** tensão de 0 a 100 por noite, com 20 acontecimentos. Escolhe por noite, fase, tensão e intervalo, não repete o último e dá alívio depois dos fortes.
- **Fio condutor:** a loja tem seis corredores, mas placas, monitores, etiquetas e clientes insistem no corredor 7.
- **Criaturas originais, que aparecem e somem:** o Gerente (escritório), a Carga (caminhão na doca), o Repositor (corredores, câmara fria, banheiro), o Rastejante (teto do corredor técnico) e o Vigia (estacionamento).
- **Outros:** clientes sem rosto, falas impossíveis, visitante em área proibida, carro de que ninguém desce, batidas na porta lacrada, sussurros, carrinho que anda, portas, placas e prateleiras que mudam, monitores, silêncio total.
- **Falta de energia:** apaga a loja e para os caixas até alguém religar o quadro no corredor técnico.
- **Áudio:** 34 sons com volume por categoria nas opções (tecla M). Origem em [AUDIO.md](AUDIO.md).
- **Conforto:** no máximo três piscadas por segundo e a opção de reduzi-las.
- **Pedidos do usuário:** preparação de 1 min 30 s, clientes que chegam de carro, e os gráficos (produtos detalhados, forro, luz, objetos de cena).

### Progressão

| Noite | O que pode acontecer |
|---|---|
| 1 | Ruídos, luzes, portas, carrinho, placas; no fim, um vulto ao longe, uma vez |
| 2 | Mais o Vigia, o Repositor, o Gerente, a Carga, clientes estranhos e luzes que apagam |
| 3 | Mais o Rastejante |
| 4 em diante | Mais o apagão, com intervalos cada vez menores |

### Testes de 19/12/2026

| Teste | Resultado |
|---|---|
| Unidade | 37 de 37 |
| Arquivo montado | 11 de 11 |
| Dentro do jogo, Etapa 5 | 13 de 13 |
| Dentro do jogo, Etapas 1, 2 e 3 (regressão) | 27 de 27, 12 de 12 e 15 de 15 |
| Dentro do jogo, com 2 jogadores e o terror da noite 1 ligado | 11 de 11 |
| Desempenho em oito pontos da loja, com os gráficos novos | 39 a 58 FPS |

### Falta conferir

- [ ] **Como os sons soam.** O teste garante que carregam e tocam na hora certa, mas não avalia volume nem clima.
- [ ] Ritmo dos sustos em noites inteiras.
- [ ] As noites 2 em diante com vários jogadores. Com dois, só a noite 1 foi testada.
- [ ] Toque e controle.

### Problemas encontrados e resolvidos

| Problema | Causa | Solução |
|---|---|---|
| Clientes sem rosto continuavam com rosto | O rosto é a textura da cabeça, e não um adesivo | Troca a textura e guarda a original |
| Cliente preso ao descer do carro | Duas vagas vizinhas deixavam 4 studs | Vagas alternadas |
| Carro dava um salto | O relógio do servidor é corrigido durante o jogo | A diferença é absorvida aos poucos |
| Geladeiras mudas | O mapa chega ao cliente depois do controlador | Elas são ligadas conforme chegam |

### Decisões

- **As criaturas são próprias**, montadas com peças. Os jogos de referência inspiraram situações, e não personagens.
- **Câmeras de segurança e passagens secretas** (seção 9.2) ficaram para a Etapa 7, com investigação e desbloqueios. Por enquanto só os monitores sofrem interferência.
- **Nada machuca o jogador ainda.** Perseguição, ataque e resgate são da Etapa 6.

## Revisão depois da primeira partida (19/12/2026)

> O ritmo dos sustos e das tarefas mudou de novo: veja a segunda revisão, logo abaixo desta.

O usuário jogou três noites e só viu um monstro, uma vez. O registro mostrou 52 acontecimentos, quase todos longe ou fora da vista. Também pediu loja menor, posto de gasolina, noites mais curtas e passos audíveis.

### O que mudou

- **Loja:** de 120 para 64 studs de largura, com 3 corredores e os 15 produtos divididos neles. O corredor do meio leva direto ao depósito. São 2 caixas, e não 3.
- **Posto:** 3 bombas cobertas. Parte dos motoristas abastece sozinha; os outros buzinam e esperam um funcionário, que liga a bomba, fica por perto e recebe. Quem se afasta interrompe o abastecimento. Há tarefa individual e da equipe.
- **Motivos para sair:** as bombas, a sujeira do pátio e o quadro de energia, que agora fica do lado de fora.
- **Noites:** 7 minutos (1 + 4,5 + 1,5), e não 10,5.
- **Passos dos clientes:** volume oito vezes maior e ritmo conforme a velocidade.
- **Celular:** a lista de tarefas mostra só nome e progresso em telas de toque.

### Sustos

- **Reagem ao jogador:** alguém atrás da porta que ele abre, uma figura que se aproxima enquanto ele abastece, algo no caminhão quando o pedido chega.
- **São montados em volta dele:** algo às costas até ele se virar, um rosto no vidro, luzes que se apagam na direção dele, o Rastejante no teto do corredor em que está.
- **Têm impacto:** som, tranco na câmera, bordas escuras, e a criatura avança antes de sumir.
- **Só conta o que alguém sentiu.** Depois de 28 s sem susto, só sustos são sorteados; depois de 50 s, vem um que funciona em qualquer lugar.

### Testes

| Teste | Resultado |
|---|---|
| Unidade / arquivo montado | 39 de 39 / 11 de 11 |
| Etapas 1, 2 e 3 na loja nova | 27 de 27, 12 de 12 e 15 de 15 |
| Etapa 5: cada susto, posto, carros, energia e passos | 21 de 21 |
| Noite 1 inteira, jogador automático | 12 sustos, maior intervalo 67 s |
| Noite 2 inteira, jogador automático | 10 sustos, maior intervalo 56 s |
| Dois jogadores na loja nova | 11 de 11 |

O número de sustos varia com o sorteio. Durante os ajustes, versões anteriores da noite 1 falharam duas vezes: 5 sustos na primeira, e um intervalo de 127 s depois. As correções são o susto garantido e a contagem só do que foi sentido.

A versão final foi medida uma vez na noite 1 e na Etapa 5. Os outros testes são anteriores aos últimos ajustes: a noite 2, à contagem do que foi sentido; as Etapas 1 a 3 e os dois jogadores, também ao susto garantido. As Etapas 1 a 3 rodam sem terror e sem posto; o teste com dois jogadores, sem posto.

### Progressão

| Noite | O que pode acontecer |
|---|---|
| 1 | Todos os sustos e criaturas, com intervalos maiores |
| 2 em diante | Mais o apagão; a tensão sobe e os intervalos diminuem até a noite 5 |

### Falta conferir

- [ ] Se os sustos assustam, e se não são demais.
- [ ] Volume dos sons novos: buzina, passos, susto.
- [ ] O ritmo do posto junto com o caixa, jogando sozinho.
- [ ] Posto e sustos com dois ou mais jogadores.
- [ ] Celular de verdade, inclusive a lista de tarefas compacta.
- [ ] Noites 3 em diante.

## Segunda revisão: menos coisa ao mesmo tempo (19/12/2026)

Depois de jogar a versão anterior, o usuário achou que havia coisa demais acontecendo junto e que o Repositor, de tanto aparecer, não dava mais medo. Pediu também portas que se fechem sozinhas, menos a da frente.

### O que mudou

- **Portas:** fecham 2,5 s depois de abertas, se nenhum jogador estiver na passagem. A da frente fica como a deixarem, inclusive aberta depois que um cliente entra.
- **Repositor:** saiu de todos os outros sustos. Só aparece atrás de uma porta que alguém abre, no máximo duas vezes por noite. Está de costas, vira só a cabeça e avança.
- **Um susto por vez**, com pelo menos 40 s de respiro depois, sem nenhum outro acontecimento estranho. Cada susto tem limite por noite. Um susto só é forçado depois de 95 s, e não mais 50.
- **Posto, clientes e sujeira:** chegam mais espaçados. Nunca há mais motoristas esperando ajuda do que jogadores, e as buzinadas são mais raras.

### Defeitos encontrados no registro da partida

| Problema | Causa | Solução |
|---|---|---|
| Luzes piscando e rosnados a cada 4 s no fim da noite | Um susto sem espaço para acontecer piscava a luz, desistia e tentava de novo | Só começa se houver espaço, e espera 20 s para tentar outra vez |
| Acontecimentos empilhados | Um susto que ninguém via fazia o próximo vir em 3 s | Se ele durou, vem uma pausa de 10 s |
| A cabeça do Repositor virava para longe do jogador | Ele já nascia de frente | Nasce de costas |

### Testes

| Teste | Resultado |
|---|---|
| Unidade / arquivo montado | 40 de 40 / 11 de 11 |
| Etapas 1, 2, 3 e 5 | 28 de 28, 12 de 12, 15 de 15 e 20 de 20 |
| Dois jogadores, sem o posto | 11 de 11 |
| Noite 1 inteira, jogador automático | 5 sustos, intervalos de 42 a 93 s, Repositor 2 vezes |
| Noite 3 inteira, jogador automático | 5 sustos, intervalos de 40 a 127 s, Repositor 2 vezes |

Cada noite foi medida uma vez; o sorteio muda a cada partida. Nas duas, as tarefas da equipe ficaram prontas, menos a conferência do estoque, que o jogador automático não faz.

O desempenho com clientes mediu 33 FPS, contra 38 e 42 antes. Havia outra janela do jogo aberta, o que pode explicar a diferença. **Falta medir de novo só com uma.**

### Falta conferir

- [ ] Se o ritmo ficou bom, e se o Repositor voltou a assustar.
- [ ] Se abrir portas carregando caixas não ficou cansativo.
- [ ] Desempenho com uma só janela aberta.
- [ ] O que já faltava: volume dos sons, posto com dois ou mais jogadores e celular de verdade.

## Conferência por imagem (19/12/2026)

A pedido do usuário, o jogador automático jogou 2 minutos no Studio e cada criatura foi fotografada em seu lugar. As fotos mostraram o que os testes não viam:

| Problema | Solução |
|---|---|
| No avanço, a tela mostrava o peito da criatura, e não o rosto | Ela se abaixa até a altura dos olhos, com uma luz fraca no rosto |
| O aviso de interação cobria o rosto | Some por 1,3 s durante um susto |
| Vigia escondido atrás do letreiro e das revistas | Passou para o lado livre da janela |
| No susto das luzes, uma placa cobria a cabeça do Gerente | Ele agora avança |
| Pontinhos brancos nas roupas escuras | Eram fios claros do material Fabric; trocado por Rubber |
| Rastejante quase da cor do forro | Pele escura |
| "Bomba N: abastecer" aparecia nos corredores e sobre a fala do motorista | Só até 38 studs, e mais alto |

Depois disso: unidade 40 de 40, arquivo 11 de 11, Etapa 1 28 de 28 e Etapa 5 20 de 20. As noites inteiras e as Etapas 2 e 3 não foram repetidas. O cliente sem rosto não saiu nas fotos. O desempenho mediu 32 FPS, de novo com outra partida aberta.

## Etapa 6: Criaturas e sobrevivência

### Pronto

- **O Funcionário:** criatura própria, com avental da loja, boné sobre os olhos, dentes demais e o crachá do corredor 7. É a única que caça; as outras continuam só assustando.
- **Quando:** no encerramento, da noite 2 em diante, por cerca de 1 minuto. Da noite 4 em diante, também no meio do expediente, por 45 s. Nos 12 s antes e durante a caçada nenhum outro susto acontece.
- **Inteligência:** IDLE, PATROL, DETECT, CHASE, ATTACK, SEARCH e RETURN, no servidor. As regras estão em `HunterBrain`, sem nada do Roblox, e são testadas fora do jogo.
- **Percepção:** cone de visão com paredes no caminho, e audição para quem corre, portas e rádios.
- **Movimento:** rota pelo PathfindingService. Abre portas fechadas, e isso o atrasa.
- **Como escapar:** correr (ele é mais rápido que andar e mais lento que correr), sair da vista, entrar em um dos 4 armários ou ligar um dos 3 rádios. Esconder-se à vista dele não adianta, e o ar do armário dura 22 s.
- **Cair e resgatar:** quem é pego cai e espera 45 s, 30 s na segunda vez e 18 s depois. Um colega segura E por 3,5 s para levantá-lo.
- **Sozinho:** uma segunda chance por noite.
- **Morrer:** fica fora até a noite seguinte, acompanhando os colegas pela câmera.
- **Pagamento:** com morte na equipe, 80%. Com todos fora, a noite fracassa, paga 40% e se repete.
- **Variedade, e não só força:** nas noites avançadas não fica mais rápido. Há a segunda caçada e, da noite 5 em diante, ele às vezes abre o armário perto de onde procura.

### Decisões

- **Caçada no encerramento:** a loja já está vazia, e não disputa a atenção com clientes e posto, o que o usuário tinha apontado como excesso.
- **Noite 1 sem caçada**, para aprender o trabalho.
- **Sem física:** o corpo é movido pelo servidor e suavizado em cada cliente, para não prender em móveis.

### Testes

| Teste | Resultado |
|---|---|
| Unidade / arquivo montado | 46 de 46 / 11 de 11 |
| Etapa 6, um jogador | 10 de 10 |
| Dois jogadores: trabalho, resgate, morte, fracasso da equipe | 14 de 14 |
| Etapas 1, 2, 3 e 5 (regressão) | 28 de 28, 12 de 12, 15 de 15 e 20 de 20 |
| Noite 2 inteira, jogador automático | 1 caçada, 4 sustos, sem quedas |
| Noite 4 inteira, jogador automático | 2 caçadas, 5 sustos, sem quedas |

O jogador automático passa a caçada inteira nos armários, então essas noites não dizem se ela é difícil ou fácil demais. O teste com dois jogadores roda sem o posto e sem a criatura: as quedas são provocadas pelo teste.

### Problemas encontrados e resolvidos

| Problema | Causa | Solução |
|---|---|---|
| Depois de perder alguém de vista, ela ainda sabia onde a pessoa estava | A posição real era usada por 2,6 s | Só por 0,5 s; depois vai até onde a viu por último |
| Erro no diretor quando um susto atravessava a virada da noite | A contagem já tinha sido zerada | Tratado; visto no registro de uma partida longa do usuário |
| Avisos de interação apareciam para quem estava caído | O cliente não olhava o estado | Somem até a pessoa se levantar |
| O fundo do vestiário era um beco sem saída para ela | Mesa no meio da sala | Mesa encostada na parede |

### Falta conferir

- [ ] **Dificuldade:** se dá para escapar com justiça, e se 1 minuto é demais ou de menos.
- [ ] Volume dos sons da caçada: passos, coração, grito e rádio.
- [ ] A caçada com dois ou mais jogadores de verdade.
- [ ] Toque e controle: correr, entrar no armário e segurar o resgate.
- [ ] Desempenho com seis jogadores.

## Terceira revisão: personagens, monstros e o lado de fora (20/12/2026)

Pedido do usuário depois de jogar a Etapa 6.

- **Menos carros:** um a cada 100 a 140 s no posto, e quase nenhum cliente de carro. Mais clientes a pé.
- **Lá fora só para abastecer:** a sujeira do pátio e o quadro de energia foram para dentro. O quadro fica no corredor dos funcionários.
- **O Vigia:** do lado de fora, anda na direção de quem saiu sempre que ninguém olha para ele. Se encosta, é susto, e a pessoa acorda na porta da loja. A neblina fecha e o vento toma o lugar dos sons da loja.
- **Clientes:** corpos realistas oficiais do Roblox. Cerca de 7 em cada 100 são uma visita rara, com fantasia.
- **Monstros:** refeitos com corpos humanos deformados. A Carga continua com o modelo antigo.
- **Susto de tela inteira:** o rosto cobre tudo, inclusive o HUD, e a tela fica preta por cerca de 1 s. Usado pelo Repositor, pelo Rastejante e pelo Vigia.
- **Repositor e Rastejante raros:** no máximo uma vez por noite, e nunca em duas noites seguidas. O Rastejante agora apaga a loja e cai de cabeça para baixo diante da pessoa.

### Testes

Unidade 46 de 46, arquivo 11 de 11, Etapa 5 18 de 18. Noite 2 inteira com jogador automático: 5 de 5, com 4 sustos, 3 de tela inteira.

Não foram repetidas depois destas mudanças: Etapas 1, 2, 3 e 6, e o teste com dois jogadores. **O desempenho com os corpos novos não foi medido.** Também não foram vistos: a boca do Vigia se abrindo no susto e o cliente sem rosto no corpo novo.

## Quarta revisão: sustos, loja velha e o lado de fora (20/12/2026)

Pedido do usuário depois de jogar a terceira.

- **Um susto de tela inteira para cada monstro**, com cena e grito próprios. O rosto do Vigia começa em branco e a boca se rasga; o Gerente sobe e estala o pescoço.
- **Rastejante** vem do teto, pelo chão ou por cima do caixa enquanto se registra um item. As três vindas contam como uma, no máximo uma vez por noite.
- **Loja envelhecida:** reboco caído, mofo, forro furado, piso faltando, poças, ferrugem, vidro trincado e lâmpadas falhando (`tools/map/Wear.luau`).
- **Lado de fora:** os postes se apagam um a um, vultos atravessam correndo, e o Vigia avança quando a luz do posto falha, mesmo sendo olhado.
- **Gerador:** a energia se religa nele, no pátio lateral, com uma luz fraca que nunca apaga. A loja sem energia ficou um pouco menos escura.

## Etapa 7: Investigação, equipamento e salvamento

### Pronto

- **11 documentos**, que contam a história do corredor 7. Quatro só aparecem a partir das noites 2, 3 e 4.
- **Diário (J):** o que já foi lido, o que falta e os números conhecidos da senha. Cada documento novo rende $15.
- **Sala lacrada:** abre com uma senha de quatro números, sorteada a cada servidor. Cada número está em um papel rasgado, em 4 de 10 lugares. Vale $150 na primeira vez. Lá dentro, a escala já tem o nome de quem está jogando, e alguém aparece na saída.
- **Câmeras:** seis, no painel da sala de segurança. Às vezes mostram alguém que não está na loja.
- **Equipamento**, com o dinheiro do jogador: lanterna ($120), rádio de pilha que atrai a criatura ($180, após a noite 2) e kit de socorros ($260, com 4 pistas).
- **Desbloqueios:** por noite sobrevivida ou por pistas. O Crachá de veterano agora pede a noite 3.
- **Salvamento:** ver o README.

### Decisões

- **A loja salva é a de quem abriu o servidor.** Quem visita só fica com a noite do amigo se ela estiver à frente da sua.
- **Trava por servidor:** dois servidores nunca gravam a mesma pessoa ao mesmo tempo. Se um cair sem soltar a trava, ela expira em 10 minutos; até lá a pessoa joga com um aviso de que nada será salvo.
- **Quem está nas câmeras não some do lugar:** o corpo continua na sala de segurança, e pode ser pego.

### Testes

| Teste | Resultado |
|---|---|
| Unidade / arquivo montado | 53 de 53 / 12 de 12 |
| Salvamento entre servidores, com um DataStore de mentira | Dentro dos 53: troca de servidor, visita, trava e queda do serviço |
| Etapa 7, um jogador | 9 de 9 |
| Etapas 1, 2, 3, 5 e 6 (regressão) | 32 de 32, 12 de 12, 15 de 15, 20 de 20 e 10 de 10 |
| Noite 2 inteira, jogador automático | 5 de 5: 4 sustos, pelo menos 42 s entre eles |
| Dois jogadores: cair, resgatar e morrer | 4 de 4 |
| O Vigia do lado de fora e o gerador | 2 de 2, antes da Etapa 7 |

O teste completo com dois jogadores (trabalho dividido) não foi repetido. As Etapas 1, 3 e 5, a noite e o resgate rodaram antes da última mudança, que tirou a sombra dos clientes.

**Desempenho** no Studio, com 3 ou 4 clientes: 35 a 36 FPS. Duas medições deram 14 e 15 FPS com outro projeto testando ao mesmo tempo no mesmo computador. As medições variam uns 7 FPS para mais ou para menos. `studio-test.ps1 perf` mede o custo de cada parte. Celular não foi medido.

### Falta conferir

- [ ] Salvar e carregar em uma experiência publicada. Os testes usam um DataStore de mentira.
- [ ] Sustos novos, volume dos gritos e o medo lá fora, jogando.
- [ ] Toque e controle: teclado da senha, câmeras e botões de equipamento.
- [ ] Se a lanterna não deixou o jogo claro demais.
- [ ] Diário, câmeras e sala lacrada com dois ou mais jogadores.

## Etapa 8: Conteúdo adicional

### Pronto

- **Mostra de sustos** (`build/AbandonedStoreSustos.rbxl`): o jumpscare de cada uma das 7 criaturas e as 11 situações em que elas aparecem, uma atrás da outra.
- **História em capítulos.** Cada noite tem título; a 7ª termina em um de dois finais. Depois dela o jogo continua, alternando as noites especiais.
- **Noites com regra**, sempre à vista no alto da tela, com uma barra de quanto falta para quebrá-la:
  - **3. Sem rosto:** todos os clientes são altos e sem rosto. Encarar um dá susto. É a ideia do usuário.
  - **4. Meia-luz:** as áreas se apagam sozinhas; quem não acende a tempo leva um susto.
  - **6. Silêncio:** com a loja aberta, correr dá susto.
  - Na terceira vez na mesma noite, a pessoa cai.
- **Corredor 7** (noites 5 e 7): no encerramento, uma passagem se abre na sala lacrada para um corredor debaixo da loja, com prateleiras repetidas, etiquetas com o nome de quem joga e uma fila de costas. No fundo está o livro de ponto (noite 5) ou a chave geral (noite 7).
- **A Fila**, criatura nova: todos os clientes da fila em um corpo só, com várias cabeças. Quando alguém mexe no balcão, ela vem apagando as luzes. Andando, ela alcança; correndo, dá para escapar. Quem é alcançado acorda na sala lacrada.
- **Finais:** desligar o corredor e voltar, ou deixar a noite 7 passar. Ficam salvos e aparecem no diário.
- **Tarefas novas:** conferir os aparelhos (geladeiras, câmara fria e doca) e fazer a ronda pelas câmeras.
- **Produtos novos:** café, pilhas e velas, no outro lado da gôndola 3.

### Decisões

- **Uma ameaça por vez:** a regra ocupa o expediente; o corredor, o encerramento. Nessas noites a caçada daquela fase não acontece, e os outros sustos ficam mais espaçados.
- **O corredor só existe nas noites dele:** fica guardado e é posto no mapa no encerramento, então não pesa nas outras.
- **Quem encara é medido no cliente do jogo**, o único que sabe para onde a câmera aponta. O servidor confere distância e direção antes do susto.
- **Os outros supermercados** (Super Center, Forgotten Store e Sector 09) ficaram de fora: cada um é um mapa novo inteiro, com clima e criaturas próprios. O código já aceita outro mapa sem mudanças grandes.

### Testes

| Teste | Resultado |
|---|---|
| Unidade / arquivo montado | 56 de 56 / 13 de 13 |
| Etapa 8, um jogador | 8 de 9; a falha foi um toque perdido no painel da doca, que passou na rodada anterior e agora o teste repete |
| Mostra de sustos | 7 criaturas e 11 de 11 situações |
| Etapas 2 e 3 (regressão) | 12 de 12 e 15 de 15 |

**Ainda não rodados depois da Etapa 8:** as Etapas 1, 5, 6 e 7, a noite inteira e o teste com dois jogadores. A Etapa 2 mudou: são 18 produtos, e a gôndola 3 andou 1,5 stud.

## Ajuste de 21/12/2026

A pedido do usuário, os clientes comuns voltaram ao corpo padrão do Roblox, com pele, camisa e calça sorteadas e as animações padrão. As visitas raras fantasiadas continuam. Etapa 2: 12 de 12.

## Ajustes de 21/12/2026 (2)

- **Até 4 jogadores** por loja (GameConfig.MaxPlayers). Ao publicar, o tamanho do servidor deve ser 4.
- **Jumpscares sem aviso:** a cena começa no primeiro quadro, já colada ao rosto, e dura menos de 1 s. Os preparos antes de cada susto (rosnado, esperas, tempo sendo visto) ficaram bem mais curtos. O cliente do jogo agora tem uma cópia de cada criatura, então o susto não espera o corpo chegar pelo mapa.
- **Corredor dos funcionários** 3 studs mais largo: tudo o que vem depois dele foi empurrado para trás pelo gerador do mapa.
- **Depósito** com a porta à esquerda, fora da linha entrada → porta dos funcionários.
- **Pilhas do depósito** em 4 fileiras de até 5, com espaço para passar entre elas, um corredor diante de cada fileira, placa mais alta com a cor da caixa e uma faixa da mesma cor no chão. O armário de esconder do depósito foi para o fundo.

Conferido só fora do Studio (unidade 56 de 56, arquivo 13 de 13, incluindo a circulação a pé até cada pilha). O usuário testa no jogo.

## Depósito refeito (24/12/2026)

- As 4 fileiras viraram **dois corredores largos e retos**, com pilhas dos dois lados e volta livre nas duas pontas: o da porta tem frios, bebidas e mercearia; o da devolução, limpeza, higiene e outros. Cada um tem uma placa pendurada na entrada.
- **Placas na diagonal**, legíveis da entrada do corredor e também na volta (texto nas duas faces).
- **Ponto de pegar acima das caixas** e com alcance de 8 studs, como o das prateleiras: as pilhas vizinhas não o encobrem mais.
- A placa fica **amarela, com "REPOR"**, quando a prateleira daquele produto está com 40% ou menos (EconomyConfig.LowShelfRatio) e ainda há caixas.

Sem testes, a pedido do usuário: ele confere no jogo.

## Monstros esculpidos (23/12/2026)

Os monstros feitos de peças simples deram lugar a oito modelos esculpidos (ver docs/MONSTROS.md). Gerente, Funcionário e Repositor trocaram só a cabeça; Rastejante, Carga, A Fila e o Vigia, o corpo todo. No susto do Vigia aparece um rosto que não se vê fora dele. A Carga agora salta até os olhos. Créditos dos autores na tela de Opções.

**Pronto desde o primeiro instante:** cada criatura fica montada e desenhada, escondida, em um quadro minúsculo da tela; o susto só a amplia. Montar na hora mostrava um corpo sem rosto por alguns décimos de segundo.

**Conferido no Studio:** tamanho, direção e rosto dos sete, em fila (`monstros`), e o susto do Repositor abrindo já no rosto. **Não conferido:** cada monstro no lugar dele durante uma noite, o peso no celular e a tela de créditos.

## Monstros que se mexem e o lado de fora escuro (23/12/2026)

A pedido do usuário:

- **Os quatro de corpo inteiro ganharam esqueleto e animação** (ver docs/MONSTROS.md).
- **O Vigia não fica mais parado quando encarado:** continua vindo, bem devagar (OutsideConfig.WatchedSpeed).
- **Lá fora é escuro de verdade.** A neblina era cinza-clara e iluminava a noite; agora é preta. Dois postes e metade das lâmpadas do posto estão queimados, e a placa, a entrada e o totem brilham menos.
- **O que só quem sai percebe** (OutdoorsController): passos que seguem os seus e param um instante depois; olhos no escuro, que se fecham quando encarados; lâmpadas que falham (não com "Reduzir luzes piscando").

- **Defeito antigo corrigido:** para saber se alguém encarava o Vigia, o jogo olhava o ponto em que ele surgiu, e não onde ele estava.

Teste do lado de fora no Studio: 2 de 2. A fila de monstros (`monstros`) mostrou os quatro se mexendo e os rostos dos sustos certos. **Não conferido:** uma noite inteira, o celular e o teste completo dos sustos.

## Mais medo: o cliente falso, o ritmo e os avisos (23/12/2026)

Primeiro pacote da pesquisa de jogos de terror (Shift At Midnight, Alien: Isolation, The Convenience Store, Doors, P.T., The Exit 8), aprovado pelo usuário.

- **O cliente que não é gente** (ImpostorConfig): um por noite, dois a partir da 4ª, fora a noite dos sem rosto. Sinais: pescoço torto, cabeça que segue a pessoa até de costas, pernas que não se mexem, passos sem som ou a frase do cliente anterior repetida. Na noite 1 vêm só os fáceis de ver. **Nenhum aparece nas câmeras.**
- **Recusar** (segurar R, Y no controle ou o aviso no celular): se não for gente, rende $25; se for, custa $10 e a venda.
- **Atendido, ele volta** na mesma noite, uma vez, com a cor da camisa que usava, e caça como o Funcionário. Nas noites com caçada no encerramento, vem no lugar dele, para ser uma ameaça por vez. Nas outras, vem de 35 a 60 s depois, por 35 s, com o sino da porta. Quem o atendeu não é avisado.
- **Cliente sem rosto** fora da noite 3 também é um deles. O bilhete do caixa 1 (CashierNote) agora explica os sinais.
- **Ritmo** (HorrorConfig.Gaps): depois de cada susto se sorteia quanto falta para o próximo, de 45 s a 2 min 30 s, com calmarias em que nada acontece. Uma vez por noite, no máximo, dois sustos seguidos (9 a 15 s). O total por noite ficou parecido. O respiro mínimo de 40 s continua nos outros casos.
- **Avisos** (OmenConfig): Vigia, unhas no vidro; Gerente, um toque de telefone; Rastejante, algo no forro; Repositor, latas atrás da porta; Carga, pancadas na doca. Pouco mais da metade dos sustos sorteados deles vem com o aviso antes, e às vezes o aviso não dá em nada.
- **Defeito antigo corrigido:** os clientes não viravam a cabeça para quem chegava perto, porque o Roblox trocou o tipo da junta do pescoço. Agora viram.

Unidade 58 de 58, arquivo 13 de 13. No Studio, com um jogador: cliente falso 3 de 3 (sinais e avisos, recusa, engano, volta) e Etapa 2 12 de 12. **Não conferido:** como os sinais ficam a olho, o ritmo e os avisos em uma noite inteira, os dois avisos lado a lado no celular e no controle, e duas ou mais pessoas.

## Ideias para o futuro

- Do resto da pesquisa: o Funcionário que aprende o esconderijo preferido, e o colega falso com dois ou mais jogadores.
- ~~Noites com regra própria~~: feito na Etapa 8, com a noite dos sem rosto.
- Os outros três supermercados do plano.

## Ajustes de 24/12/2026 (2)

- **Clientes sem cabeça:** o Studio perdeu o login da conta no meio da partida (respostas 401 no registro), e o Roblox deixou de entregar a cabeça dos clientes e as malhas do Gerente, do Repositor e do rosto do Vigia. O `ModelCheckController` agora avisa quando isso acontece e põe a cabeça clássica no lugar da que faltar.
- **Encher as prateleiras:** tecla **P**, ou `/repor` no chat. Só no Studio e para o dono da experiência (`AdminService`).
- **Depósito** 6 studs mais largo e 6 mais fundo que o resto do prédio: corredores de 9,5 studs e volta larga na frente e no fundo.
- **Vigia no posto:** anda a 7 studs/s (eram 4), 3 quando encarado, e some assim que o último jogador entra.
- **Câmeras:** o susto só vem para quem fica na mesma câmera do começo ao fim; trocar ou sair o desfaz. Antes vinha mesmo depois da troca.
- **Gerente** (`ManagerScares`): ataca 0,3 s depois de ser visto; se ninguém atende o telefone em 11 s, ele vai até a pessoa. Olhos acesos no escuro e cena nova no susto.
- **Rastejante** virou aranha (docs/MONSTROS.md) e **sons** novos em todos os sustos (docs/AUDIO.md).

## Tipos de susto (24/12/2026)

- **24 cenas** de tela inteira, três por criatura, que se revezam sem repetir (`JumpscareActs`). Além da cena própria de cada uma, há cinco tipos comuns: **Charge** (a luz falha três vezes e ele vem chegando), **Peek** (espia pelo canto da tela, com o jogo à vista), **Drop** (cai de cima, de ponta-cabeça), **Twice** (golpeia, recua e golpeia de novo) e **Sweep** (passa na frente e volta).
- **Cliente falso:** a cabeça dele vinha deitada, de propósito, na volta para caçar; agora fica reta. Disfarçado, só vira e pende a cabeça quando está parado, e bem menos que antes.
- As 24 cenas rodaram no Studio sem erro. A variante `sustos` mostra as três de cada criatura.

Modelos novos, aprovados pelo usuário em 24/12/2026: o corpo do Vigia e o do Repositor (docs/MONSTROS.md). O boneco costurado, que seria o cliente falso, foi bloqueado pela moderação do Roblox e retirado.

Descartados: cópias de personagens de outras obras (Silent Hill, Slender, Art the Clown) e dois modelos cuja descrição só permite uso não comercial, apesar da licença.

## Ajustes de 26/12/2026

- **Gerente:** o pescoço esticado e torto soltava o rosto do corpo; agora a cabeça é reta e entra no colarinho. Em seguida ele ganhou o corpo inteiro do modelo, de terno e sem sangue (docs/MONSTROS.md).
- **Câmeras:** o painel da noite e a lista de tarefas somem enquanto se assiste, porque cobriam o relógio da imagem. A aparição respeita o intervalo mínimo entre sustos.

## Sombras, tela limpa e a loja que muda (27/12/2026)

- **Sombras:** as 3 luminárias acesas mais próximas de quem olha fazem sombra (`ShadowController`, `ShadowConfig`). Opção "Sombras das luzes" no menu; no celular começa desligada.
- **Tela:** a lista de tarefas virou um painel com uma tarefa só, a que acabou de avançar ou a próxima por fazer. A lista inteira abre com Tab, R3 ou um toque, e sozinha por 9 s no começo da noite.
- **A loja muda e fica mudada** até a próxima preparação (`StoreChanges`), só quando ninguém está olhando, até três vezes por noite, uma de cada tipo: uma placa passa a dizer 7; duas prateleiras próximas trocam de produto; um cartaz vira "DESAPARECIDO" com o nome de alguém da equipe; aparece uma porta 7 no corredor dos funcionários, que bate uma vez quando alguém chega perto. Substitui a placa que mudava e voltava em 20 s.

Unidade 59 de 59, arquivo 13 de 13. **Não aberto no Studio:** nada disto rodou dentro do jogo ainda, nem o teste novo da Etapa 5. Falta ver o peso das sombras no PC e no celular.
