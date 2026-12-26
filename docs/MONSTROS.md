# Modelos dos monstros

Pesquisa de 22/12/2026, aprovada pelo usuário em 23/12/2026. **Importados em 23/12/2026** na conta do dono do jogo; as malhas estão em `assets/Monsters.rbxm`. Todos estão no Sketchfab com licença CC Attribution (CC-BY): podem ser usados em jogo, inclusive com lucro, **com crédito ao autor**. Licença, autor e número de faces conferidos na página de cada um.

| Monstro | Modelo | Autor | Faces | Página |
|---|---|---|---|---|
| Gerente | Realistic Zombie Hitman | Jungle Jim | 93.271 | https://sketchfab.com/3d-models/8293bad9869e4a4d8a5f864c58b25a40 |
| Vigia (rosto) | Blind Creature Head | fercho gunses | 200.006 | https://sketchfab.com/3d-models/ab5ed6138d274c879646104a5442e94f |
| Vigia (corpo) | Terrifying Hooded Horror Woman | PurplePoint | 39.986 | https://sketchfab.com/3d-models/f59d17be392f4494a5b85d927df48ffd |
| Repositor (corpo) | Man Hybrid | Robin Mikalsen | 83.728 | https://sketchfab.com/3d-models/5941dd1ea0354978a57249fb0606f7a9 |
| Pernas do Repositor (só a animação de andar) | ManThing | Shedmon | 27.606 | https://sketchfab.com/3d-models/afad51522f28489aa4ce7f50caf0cf66 |
| Funcionário | Horror mask | Bulat.Shakirov | 63.452 | https://sketchfab.com/3d-models/c548becf104644dd802e158848c8f6b4 |
| Cliente falso (rosto) | Burned Male Face | 3DArtistAndrew | 63.176 | https://sketchfab.com/3d-models/6cc5026df49f435e82530076223c6616 |
| Rastejante | Shadow Stalker | DevPoly3D | 17.301 | https://sketchfab.com/3d-models/298b244a438949f99a6869961186bf99 |
| Carga | Head spider | silicat | 4.932 | https://sketchfab.com/3d-models/c8b0a9f489c04228b97c47171268ba67 |
| A Fila | Three-Head Baby Mutant | LxNazarov | 16.346 | https://sketchfab.com/3d-models/a769a92a263d47488b8fb2136c2759fb |

Descartados: o que havia na loja do Roblox (a maioria copia The Rake, Smiler, Left 4 Dead e outros, ou não diz a origem) e os "Nightmare Creature" do Sketchfab, que são cópias de um pacote pago.

## Como entram no jogo

1. Baixar cada modelo na página dele (precisa de conta no Sketchfab; de preferência em **glTF/GLB**) e pôr os arquivos em `build/monstros/original`, sem mudar o nome.
2. Preparar no Blender: solda as faces, reduz para até 9 mil triângulos, junta tudo em uma malha e uma textura de 1024 e grava `build/monstros/Monsters.glb`, com uma foto de frente de cada um.

   ```
   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --python-exit-code 1 --python tools/monsters/prepare.py
   ```
3. No Studio, com a conta do dono do jogo: importar `Monsters.glb` pelo 3D Importer (uma vez só, os oito juntos) em um lugar vazio e salvar como `build/ImportarMonstros.rbxl`. Depois, `.tools/lune/lune.exe run tools/monsters/extract build/ImportarMonstros.rbxl` grava `assets/Monsters.rbxm`.
4. Acertar tamanho, rosto e direção de cada um em `src/server/Data/CreatureMeshes.luau`. Para conferir: `tools\studio-test.ps1 monstros` mostra todos em fila e o rosto de cada susto.

Para refazer um só: `prepare.py -- Employee`.

Quem veste as criaturas é o `src/server/AI/CreatureDresser.luau`. Funcionário e o cliente falso trocam só a cabeça e continuam mexendo braços e pernas. Rastejante, Carga, A Fila, o Vigia, o Repositor e o Gerente trocam o corpo todo por uma peça só, com ossos. Um modelo que faltar não quebra nada: aquela criatura fica como era.

Os créditos ficam em `src/shared/Configs/Credits.luau` e aparecem na tela de Opções, só dos modelos em uso.

## Esqueletos e animações

Os seis de corpo inteiro passam pelo `tools/monsters/rig.py` (no lugar do `prepare.py`), que mantém o esqueleto do arquivo, junta os ossos miúdos aos vizinhos (de até 106 para uns 20) e grava `build/monstros/MonstersRigged.glb` e `src/shared/Modules/CreatureClips.luau`. Importe em um lugar vazio, salve como `build/ImportarEsqueletos.rbxl` e rode o `extract` com ele: só esses quatro são trocados. Os nomes dos ossos ("Queue_Head") não podem mudar depois de importar: a malha os procura pelo nome.

| Monstro | Parado | Andando |
|---|---|---|
| Vigia | calculado: respira, o pescoço estala de vez em quando | calculado: desliza; rápido, corrida do arquivo |
| Repositor | calculado: curvado, de braços caídos; ao notar alguém, a cabeça gira para trás | caminhada do ManThing nas pernas |
| A Fila | animação do arquivo | andar e correr do arquivo |
| Gerente | calculado: ereto, só os dedos se mexem | caminhada do ManThing nas pernas; avançando, ergue os braços |
| Rastejante | calculado: tateia com as patas, abre e fecha as mãos, gira a cabeça | calculado: oito patas que pisam de verdade |
| Carga | calculado: tamborila as patas, mexe a língua | calculado: cinco patas em roda |

Quem move os ossos é o `src/client/Controllers/CreatureRig.luau`, no jogo de cada um. A passada acompanha a velocidade, para o pé não escorregar.

## O Rastejante como aranha (24/12/2026)

O modelo esculpido continua, e o `AI/SpiderParts` acrescenta oito patas de joelho alto, abdômen com pelos, presas e seis olhos acesos. As patas são calculadas (`Modules/SpiderShape` e `Controllers/SpiderLegs`): cada pé fica cravado no chão ou no teto e só dá o passo quando o corpo se afasta.

De onde veio cada escolha:

- **Presas e abdômen grandes, e pelos:** o que mais causou medo e nojo em um estudo com 1.015 adultos ([Frontiers, 2021](https://www.frontiersin.org/articles/10.3389/fevo.2021.694569/full)). Patas mais longas também aumentaram o medo.
- **Corre, congela e corre de novo:** entomólogos com medo de aranha citam o jeito de andar, a rapidez e o inesperado ([Scientific American](https://www.scientificamerican.com/article/arachnophobic-entomologists/)).
- **Pés que pisam onde você está:** a aranha de Limbo parece inteligente porque uma pata se ajusta ao corpo do menino ([GamesRadar](https://gamesradar.com/why-making-limbos-terrifying-giant-spider-was-nightmare)).
- **Partes de gente:** os braços humanos continuam, erguidos, tentando pegar.

## Corpos novos do Vigia e do Repositor (25 e 26/12/2026)

- **Vigia:** a mulher de preto. Devagar, desliza sem mexer as pernas e sem som de passos; acima de 8 studs/s, corre com a animação que veio no arquivo. No susto, continua o rosto de boca rasgada.
- **Repositor:** o arquivo não traz esqueleto. O `rig.py` cria os ossos a partir de juntas medidas no modelo (`Joints`), pinta a calça e o colete verde da loja (`Clothes`), e os olhos brancos são peças acesas (`Eyes`, em CreatureMeshes).
- **Cliente falso:** usa o rosto queimado que era do Repositor, reto, em corpo de cliente.
- Importados com `rig.py -- juntar WatcherBody StockerBody`, que junta só os nomeados em `MonstersRigged.glb`.
- O `prepare.py` tira a cor dos pontos da malha: o Roblox a multiplica pela textura, e o Repositor saía preto.

**Não usar:** "creature (rigged)", de AZlZ, o boneco de pele costurada. O Roblox bloqueou a textura dele por violar os termos de serviço. Antes de importar um modelo novo, descartar os que mostram sangue, feridas ou costuras na pele.

## O corpo do Gerente (26/12/2026)

Do mesmo arquivo de onde vinha só a cabeça, agora entra o corpo inteiro (`ManagerBody`). O `rig.py` pinta terno, camisa e gravata (`Materials`), tira o cabelo e o sangue da pele. As juntas de braço, coxa e canela vêm no chão no arquivo; a tabela `PIVOTS`, no CreatureRig, diz onde elas ficam. Se o corpo for preparado e importado de novo, o `rig.py` já as põe no lugar, e a tabela deixa de ter efeito.
