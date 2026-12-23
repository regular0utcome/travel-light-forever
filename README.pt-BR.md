# Travel Light

**A interface some enquanto você anda, e uma bússola discreta mostra o caminho.**

Travel Light é um addon para **World of Warcraft: Forever** para quem prefere olhar o mundo em vez das barras de ação. Quando você sai andando, a interface some com um fade e deixa só a paisagem e uma bússola fininha no topo da tela. Assim que você precisa dela de novo (para falar com um NPC, lutar, abrir uma janela ou digitar), ela volta.

Não depende de nenhum outro addon, e tudo se ajusta numa janela de opções dentro do jogo: é só digitar `/tl`.

🇺🇸 [Read in English](README.md)

![Você anda com a interface inteira. Depois de alguns segundos, só o mundo e a bússola. Falou, lutou ou parou: ela volta.](docs/images/overview-pt-BR.png)

## O que ele faz

- **A interface some enquanto você anda**: depois de 10 segundos (ajustável), também em voo de táxi, e quando você deixa o jogo parado por um tempo.
- **Ela volta quando você precisa**: ao falar com um NPC, entrar em combate, abrir uma janela, digitar ou ficar alguns segundos parado.
- **O minimapa some junto**, inclusive os ícones e as áreas de missão que o jogo sempre desenha com força total.
- **Você escolhe o que fica na tela**: o nome da área já vem ligado, e dá para manter o minimapa, o chat, as barras de ação ou qualquer outra parte da interface. Os efeitos de clima do addon Atmosphere também ficam.
- **Um mundo mais limpo**: nomes sobre as cabeças, barras de vida e o círculo do alvo somem junto com a interface.
- **A coleta ao seu alcance cintila**, para herboristas, mineradores e esfoladores.
- **Uma câmera de viagem opcional**, que se afasta e se inclina para o horizonte enquanto a interface está escondida.
- **Avisos pequenos no lugar do chat** para sussurros, ataques à sua região e o que você colhe.
- **Uma bússola discreta** que aponta a missão ativa, o alfinete do mapa, o seu corpo, lugares de coleta, raros, o mestre de voo, a estalagem e os serviços mais próximos, e o seu grupo.
- **Extras opcionais na bússola**: as outras missões por perto, o nome da área, detalhes ao passar o mouse num marcador, um clique para seguir outra missão e o `/way`, que põe o alfinete do mapa em coordenadas.
- **O mapa da zona (Shift+M)** sem o resto da interface.
- **Fica desligado em masmorras, raides, campos de batalha e arenas.**
- **Em português do Brasil e em inglês**, conforme o idioma do jogo.

## Instalação

1. Baixe o addon: nesta página, clique em **Code → Download ZIP**.
2. Abra o ZIP e copie a pasta **`TravelLight`** para `World of Warcraft\_forever_\Interface\AddOns\`. A pasta precisa se chamar exatamente `TravelLight`.
3. Feche e abra o jogo de novo. Um `/reload` não basta para um addon recém-instalado.
4. No jogo, digite **`/tl`** para abrir as opções.

Para atualizar, troque a pasta `TravelLight` pela nova. Suas configurações continuam como estavam. Elas valem para a conta inteira, então todos os seus personagens usam as mesmas.

## Como funciona

Todas as opções abaixo estão na janela de opções (`/tl`), na guia de mesmo nome. Passe o mouse sobre uma opção para ver uma explicação curta; cada guia tem um botão **Restaurar padrões**. Os valores padrão aparecem entre parênteses.

### Esconder

![Andando, sumindo, escondida](docs/images/hiding-pt-BR.png)

Ande sem parar por 10 segundos e a interface some num fade de 2 segundos.

- **Esconder depois de andar por**: de 1 a 60 segundos (10).
- **Esconder também em voo de táxi** (ligado).
- **Sumir sem mexer por**: parado, sem usar o mouse nem girar a câmera, a interface some depois desse tempo (60 segundos; 0 = nunca). Mexer o mouse ou a câmera traz de volta.
- **Opacidade da interface escondida**: 0% faz sumir de vez; valores maiores só deixam a interface mais clara (0%).
- **Duração do fade de saída** (2 s) e **Duração da volta** (0,4 s).
- **Esconder o minimapa junto** (ligado): o minimapa some com o resto, os ícones e as áreas de missão se apagam e encolhem junto com ele, e ele é escondido quando o fade termina.

O botão **Pré-visualizar** esconde a interface por alguns segundos para você ver como fica.

### Voltar

![NPCs, combate, janelas, digitando, alvo, parado](docs/images/coming-back-pt-BR.png)

Com a interface escondida, ela volta quando você:

- **Fala com um NPC** (missões, vendedores...)
- **Entra em combate**
- **Abre uma janela** (mapa, bolsas, personagem...)
- **Digita** no chat ou em outra caixa de texto
- **Seleciona um alvo** (desligado)
- **Fica parado por** 5 segundos (0 = nunca). Parar só um instante não conta: a contagem recomeça se você andar de novo.

**Pescando não conta como parado** (ligado): enquanto você pesca, e até 30 segundos depois de a linha voltar, para lançar de novo, a interface continua escondida.

**Desligar em masmorras, raides, campos de batalha e arenas** (ligado).

### Na tela

![A interface inteira. Escondida, o nome da área ainda aparece. Ou fica o que você escolher.](docs/images/on-screen-pt-BR.png)

Com a interface escondida, algumas partes podem continuar visíveis:

- **Nome da área** (ligado): o nome que o jogo mostra quando você entra numa zona ou numa área.
- **Minimapa**, **Seu personagem**, **Alvo e foco**, **Bônus e penalidades**, **Acompanhamento de missões**, **Chat**, **Barras de ação**, **Barras de experiência e reputação**, **Menu do jogo e bolsas** (desligados).
- **Atmosphere** (ligado): com o addon Atmosphere instalado, a chuva, a neve, a neblina, as folhas e os outros efeitos dele continuam na tela.
- **Spoken** (ligado): com o Spoken instalado, o player, a transcrição e as legendas dele continuam na tela.
- **Suas escolhas**: clique em **Escolher na tela...**, aponte qualquer parte da interface (a janela de outro addon, uma barra, um botão...) e clique nela. A roda do mouse alterna entre a parte sob o mouse e as partes maiores que a contêm; botão direito ou Esc cancela.

### No mundo

![Nomes, barras de vida e o círculo do alvo somem com a interface. Ervas e veios ao alcance cintilam.](docs/images/world-pt-BR.png)

Com a interface escondida, o mundo também fica mais limpo. Estes somem com a interface e voltam com ela (no combate também):

- **Nomes sobre as cabeças**, **Barras de vida (placas)** e **Círculo e contorno do alvo** (ligados).
- **Balões de fala** (desligado).

São configurações do jogo: o Travel Light guarda as suas e devolve, mesmo se o jogo fechar com a interface escondida.

**Coleta ao alcance**: se você tem Herborismo, Mineração ou Esfolamento, a erva, o veio ou o corpo para esfolar mais próximo à sua frente ganha **faíscas** e um **ícone num anel**: dourado quando dá para colher, cinza enquanto ainda está longe. Para achar o objeto, o Travel Light liga os ajustes de "interagir com o alvo" do jogo fora de combate, e devolve os seus no combate e quando você desliga o realce.

### Câmera

**Câmera de viagem** (desligado, experimental): com a interface escondida, a câmera se afasta um pouco e se inclina devagar para o horizonte. Ela volta junto com a interface.

- **Afastar**: quanto a câmera se afasta (5 m), até o máximo que o jogo permite.
- **Inclinar para o horizonte**: quanto a câmera levanta o olhar, com o seu personagem mais embaixo na tela (50%; 0% = sem inclinar).
- **Experimente** esconde a interface por 8 segundos com a câmera de viagem, mesmo com ela desligada.

Se você mexer no zoom durante a viagem, a câmera fica onde você deixou. A tecla de espiar não traz a câmera de volta; o combate traz na hora. Em primeira pessoa, a câmera fica como está.

A inclinação usa a câmera experimental do jogo (ActionCam). O Travel Light guarda as suas configurações de câmera e as devolve quando a interface volta, mesmo se o jogo fechar com ela escondida. Quando essa câmera liga, o jogo mostra um aviso de "recursos experimentais", que ficaria invisível com a interface escondida; por isso, na primeira vez que a câmera de viagem inclina, esse aviso deixa de aparecer até o próximo `/reload`.

### Avisos

![Sussurros, ataques à sua região e o que você colhe aparecem onde fica o chat.](docs/images/alerts-pt-BR.png)

Com a interface escondida, o que importa aparece num aviso pequeno onde fica o chat, e some sozinho. Clique num aviso para fechá-lo.

- **Sussurros**, inclusive os do Battle.net.
- **Ataques à região onde você está**: as mensagens do canal Defesa Local, como "Ventobravo está sob ataque!". O jogo coloca você nesse canal sozinho; se você saiu dele, entre de novo.
- **Coletas**: o que veio da erva, do veio, do corpo ou da linha de pesca. A janela de saque não traz a interface de volta, e colher de novo com o aviso na tela soma no mesmo aviso.

Com a interface visível não há avisos: o chat já mostra tudo. **Testar os avisos** mostra um de cada.

### Bússola

![Alfinete do mapa, ervas e minérios, para onde você olha, missão ativa, seu corpo](docs/images/compass-pt-BR.png)

Uma barra fininha no topo da tela com as direções e, como um feixe de luz dourado, **a missão ativa** (a que você selecionou no acompanhamento ou no registro de missões) com a distância. Na base do feixe fica o marcador de missão do próprio jogo: "..." enquanto falta algo, "?" quando é hora de entregar. Por padrão ela fica sempre na tela; marque **Só quando a interface estiver escondida** se preferir que ela apareça só nessa hora.

Dá para mudar a **largura**, o **campo de visão**, a **distância do topo**, o **tamanho da fonte** e a **opacidade**, pôr uma **sombra atrás** bem suave (para céu claro e neblina), tirar os **risquinhos na linha** ou o **losango no centro**, e mostrar a **distância em** metros ou jardas.

**Clique com o botão direito na bússola** para ligar e desligar o que ela mostra, como no menu de rastreamento do minimapa.

**Passar o mouse e clicar nos marcadores** (desligado): passar o mouse num marcador mostra os detalhes, como os objetivos de uma missão, o nome de um lugar e a distância. Clicar numa das outras missões da bússola faz dela a missão que você segue.

A bússola some sozinha onde o jogo não informa a sua direção (a maioria das masmorras), com Alt+Z, em cinemáticas e nas conversas do DialogueUI.

#### Marcadores

Os feixes apontam o mais importante; os ícones pequenos mostram nome e distância quando você olha para eles.

- **Alfinete do mapa** (feixe azul): o ponto que você marca com Ctrl+clique no mapa-múndi.
- **Seu corpo** (feixe vermelho), até você ressuscitar.
- **Nome da missão acima da bússola** (desligado) e **Nome da área embaixo da bússola** (desligado).
- **Ervas e minérios**: com "Encontrar ervas" ou "Encontrar minérios" ligado no minimapa, os lugares por perto aparecem com o ícone de cada planta e minério, até 150 jardas (137 m). Os lugares conhecidos do Forever já vêm com o Travel Light; onde não houver dados, valem os lugares onde você colheu. Um lugar colhido há menos de 5 minutos fica apagado.
- **Tesouros, raros e eventos por perto**: os mesmos que aparecem no minimapa.
- **Mestre de voo mais próximo** e **Estalagem mais próxima** (da sua facção ou neutra).
- **Membros do grupo**, na cor da classe de cada um.
- **Outras missões por perto** (desligado): as outras missões do seu registro, com os marcadores de missão do jogo, mostrando onde fazer cada uma ou, já cumprida, onde entregar. As 6 mais próximas.

#### Serviços

O mais próximo de cada serviço aparece com o ícone do minimapa, até 600 jardas (549 m):

- **Reparo**: com o **equipamento gasto** (alguma peça na metade da durabilidade ou menos, esteja o reparo onde estiver), **sempre** ou **nunca**.
- **Correio**, **Banco**, **Casa de Leilões**, **treinador da sua classe** e **treinadores das suas profissões** (ligados).
- **Treinadores de Culinária, Pesca e Primeiros Socorros** (desligados).
- **Mestre de estábulo**, para caçadores (ligado).

As estalagens e os serviços do mundo clássico já vêm com o Travel Light; um que faltar é aprendido quando você o usa.

### Mapa e addons

**Mapa da zona, usar no modo imersivo** (ligado): com a interface escondida, Shift+M abre o mapa da zona sem trazer o resto da interface, e um mapa que já estava aberto continua na tela. Escolha a **moldura**: igual à do minimapa (a borda do FlareUI, se você usa o FlareUI; senão, bronze), bronze, borda grossa, borda fina ou sem moldura nova.

## Comandos

Digite `/tl` ou `/travellight`. Todo comando também funciona em inglês (entre parênteses).

| Comando | O que faz |
|---|---|
| `/tl` | Abre a janela de opções |
| `/tl bussola` (`compass`) | Abre a guia da bússola |
| `/tl bussola teste` (`compass test`) | Mostra o que o jogo passa para a bússola onde você está |
| `/tl alternar` (`toggle`) | Liga ou desliga o Travel Light (bom para uma macro) |
| `/tl ligar`, `/tl desligar` (`on`, `off`) | Liga, ou desliga |
| `/tl mostrar` (`show`) | Traz a interface de volta agora |
| `/tl andar 10` (`walk`) | Segundos andando antes de esconder (de 1 a 120) |
| `/tl parado 5` (`still`) | Segundos parado até a interface voltar (0 = nunca) |
| `/tl ocioso 60` (`afk`) | Segundos sem mexer em nada até a interface sumir (0 = nunca) |
| `/tl opacidade 0` (`opacity`) | Quanto da interface escondida continua visível (de 0 a 90%) |
| `/tl porque` (`why`) | O que está acontecendo agora, e por que a interface voltou da última vez |
| `/tl brilho` (`glow`) | O que o realce de coleta está vendo agora |
| `/tl desempenho` (`perf`) | Mede o quanto o addon pesa (ande até a interface sumir) |
| `/tl caminho 45,3 67,8 [nome]` (`way`) | Põe o alfinete do mapa nessas coordenadas, com um nome se quiser. Um nome de zona antes dos números escolhe outra zona; `/tl caminho limpar` tira o alfinete |
| `/tl camera` | Liga ou desliga a câmera de viagem; `/tl camera teste` (`test`) experimenta por 8 segundos |
| `/way ...` | O mesmo, a não ser que outro addon (o TomTom, por exemplo) já use o `/way` |
| `/tl ajuda` (`help`) | Lista os comandos |

## Teclas de atalho

Em **Opções → Teclas de atalho → AddOns → Travel Light** dá para definir três teclas:

- **Mostrar a interface enquanto segura**: uma espiada na interface enquanto você mantém a tecla apertada.
- **Esconder ou mostrar a interface agora**.
- **Ligar ou desligar o Travel Light**.

## Funciona com

O Travel Light não precisa de nenhum outro addon. Quando estes estão instalados, ele aproveita:

- **GatherMate2**: nas zonas em que ele tem dados, os lugares de ervas e minérios dele aparecem na bússola.
- **FlareUI**: o mapa da zona pode usar a mesma borda do minimapa do FlareUI, e os avisos aparecem no quadro do chat do FlareUI.
- **Atmosphere**: os efeitos de clima e ambiente continuam na tela com a interface escondida (opção na guia Na tela).
- **Spoken**: o player, a transcrição e as legendas continuam na tela com a interface escondida (opção na guia Na tela).
- **DialogueUI**: o Travel Light não atrapalha as conversas dele, e a bússola sai da frente enquanto elas duram.
- **TomTom**: o `/way` continua sendo do TomTom; o do Travel Light é o `/tl caminho`.
- **DynamicCam**: ele cuida da câmera, então a câmera de viagem do Travel Light fica desligada.

As janelas de outros addons somem junto com a interface, porque fazem parte dela. Para manter uma na tela, use **Escolher na tela...** na guia Na tela.

## Bom saber

- `/tl porque` diz por que a interface está visível ou escondida agora.
- Durante o combate não dá para escolher partes na tela.
- Se algo der errado, o Travel Light escreve uma única linha no chat, como "Travel Light: erro em ...". Por favor, [abra uma issue](https://github.com/regular0utcome/travel-light-forever/issues) com essa linha.

## Créditos

- Fonte **Marcellus**, de Brian J. Bonislawsky (Astigmatic), sob a SIL Open Font License 1.1.
- **Ícones e lugares de ervas e minérios** do GatherMate2, de kagaro, Xinhuan e Nevcairiel (GNU GPL v2 ou posterior), e dos dados dele, o GatherMate2_Data (dados do Wowhead reunidos por kagaro e Xinhuan).
- **Estalagens e serviços** do banco de dados do cMaNGOS, o [classic-db](https://github.com/cmangos/classic-db) (GNU GPL v3).
- **Ideias e técnicas**, com agradecimentos:
  - HUD Fade (MIT): a lista de ajustes do mundo e a ideia do seletor na tela.
  - FlareUI (MIT): como encolher os ícones do minimapa, e o nome da máscara redonda do minimapa do Forever.
  - Gamepad Quest Object Fix, de Aus404 (MIT): a figura do cursor do jogo no ícone de coleta, e esconder o ícone do próprio jogo com uma animação em vez de mexer nele.
  - QuietUI: a distância do ícone do jogo até o objeto.
  - Forever Loot Sparkles: o relato de que os ajustes de "interagir com o alvo" atrapalham o "lançar em si mesmo", por isso eles ficam desligados no combate.

Todo o resto, código e arte, foi feito para o Travel Light.

## Licença

O Travel Light é software livre, distribuído sob a [GNU General Public License v3.0](LICENSE). Ele inclui dados e ícones sob licenças compatíveis com a GPL (GatherMate2, GPL v2 ou posterior; classic-db do cMaNGOS, GPL v3) e a fonte Marcellus sob a SIL Open Font License 1.1. Os avisos de cada um estão em [`TravelLight/Media`](TravelLight/Media).

World of Warcraft é uma marca registrada da Blizzard Entertainment. O Travel Light é um addon feito por fã, sem ligação com a Blizzard.
