# Gravidade Zero: Game Design Document

Versão do jogo: 2.0 (entrega final N3)
Disciplina: PAC Jogos Digitais, Engenharia de Software
Integrantes: Maicon Mendes, Caue Pereire e Matheus Correia de Oliveira

## 1. Proposta

**Em uma frase:** para quem gosta de jogos curtos de exploração e raciocínio, Gravidade Zero é uma fuga de estação espacial em que cada porta se abre com uma equação e o oxigênio é o relógio.

- **Gênero:** aventura 2D com vista de cima, exploração e enigmas.
- **Público:** estudantes a partir de 12 anos e jogadores casuais, com pouca ou nenhuma experiência no gênero.
- **Sessão:** de 8 a 15 minutos para terminar as 5 fases; cada fase leva de 1 a 3 minutos.
- **Plataforma:** computador (Windows, Linux, macOS) e navegador. Teclado, com mouse opcional nos menus.
- **Diferencial:** a mecânica que dá nome ao jogo. Na fase 4 a gravidade falha e o jogador passa a deslizar com inércia, precisando frear com as botas magnéticas.

## 2. História e personagens

Ano 2187. A estação orbital AURORA-7 é atingida por uma chuva de meteoros. A energia cai, o ar vaza e o reator fica instável.

- **Lia Costa (jogador):** engenheira de manutenção. Quer sair viva, e descobre no caminho que não quer deixar a IRIS para trás.
- **IRIS:** a inteligência da estação. Guia Lia, explica cada perigo e funciona como a voz do tutorial.
- **Conflito:** a cápsula de fuga fica do outro lado da estação, atrás de portas travadas, do sistema de segurança e do hangar sem gravidade.
- **Consequência:** cada terminal resolvido muda o cenário na hora (porta abre, luz volta, gravidade retorna).

A história aparece em três momentos: abertura (a estação e os meteoros), uma conversa curta antes de cada fase e o final na cápsula. Cinco registros escondidos, um por fase, contam o que aconteceu com a tripulação.

## 3. Direção de arte

Tudo é desenhado por código com formas vetoriais 2D: linhas limpas, brilho suave e fundo escuro, como um painel de nave. Não há imagens importadas.

| Cor | Função fixa no jogo |
| --- | --- |
| Ciano `#28d7ff` | Interface, aparelhos disponíveis e o jogador |
| Verde `#3be07a` | Oxigênio, sucesso e saída liberada |
| Vermelho `#ff3b63` | Perigo: laser, drone, radiação, erro, porta travada |
| Amarelo `#ffd84a` | Objetivo atual, energia e avisos |
| Roxo `#b97aff` | Código de escape |
| Laranja `#ff9a4d` | Gravidade e reator |

Perigos nunca dependem só da cor: radiação tem borda tracejada e símbolo, lasers têm emissores e aviso piscando, drones mostram o raio de alcance.

**Fontes:** Orbitron nos títulos e rótulos (cara de painel espacial) e Rajdhani nos textos (leitura fácil em tamanho pequeno).

## 4. Mecânicas

| Mecânica | Como funciona |
| --- | --- |
| Oxigênio | Cai com o tempo (0,35 a 0,5 por segundo). Cilindros devolvem 30%. Chegou a zero, a fase recomeça. |
| Correr | Shift aumenta a velocidade e gasta a energia do traje, que recarrega sozinha. |
| Interagir | Tecla E perto de leitor, terminal, gerador, estabilizador ou saída. O aviso "[E] ação" aparece sobre o alvo. |
| Terminais | Uma equação com três alternativas. O tempo para enquanto o terminal está aberto. Errar custa 8 de oxigênio, mostra uma dica e risca a alternativa errada. |
| Coleta | Cartão, células, núcleos, código e registros são pegos ao encostar. |
| Escuridão | Na fase 2 só a lanterna do capacete ilumina, até o gerador ser ligado. |
| Radiação | Zona que drena 13 de oxigênio por segundo: atravessar correndo. |
| Lasers | Piscam em ritmo fixo, com aviso amarelo antes de acender. Dano de 10. |
| Drones | Patrulham sempre a mesma rota. Dano de 12 e empurrão. |
| Gravidade zero | O jogador acelera na direção da tecla e continua deslizando. Bate e quica nas paredes. Shift freia. |
| Destroços | Flutuam em rota fixa nas zonas sem gravidade. Dano de 7. |
| Contagem regressiva | Só na fase 5: 200 segundos até o reator explodir. |

Depois de um dano o jogador fica 1,2 segundo invulnerável e piscando.

**Pontuação:** itens e aparelhos dão pontos; ao fim da fase entram bônus de oxigênio e de tempo. **Estrelas:** 1 por concluir, 2 com 30% de oxigênio, 3 com 50% de oxigênio, nenhuma equação errada e no máximo 1 dano.

## 5. Controles

| Tecla | Ação |
| --- | --- |
| W A S D ou setas | Andar, ou dar impulso sem gravidade |
| Shift | Correr, ou frear sem gravidade |
| E | Interagir |
| 1, 2, 3 (ou setas + Enter, ou mouse) | Responder o terminal |
| P ou Esc | Pausar |
| H | Ajuda |
| F11 | Tela cheia |

## 6. Fluxo da primeira partida

| Momento | O que o jogador faz | Retorno do jogo |
| --- | --- | --- |
| Entrada | Escolhe "Nova missão" e assiste à abertura | História em 6 falas, com Enter para avançar e Esc para pular |
| Aprendizado | Anda, corre e usa o leitor da porta | Cartão de tutorial com as teclas desenhadas, um passo por vez; som e brilho confirmam cada ação |
| Desafio | Resolve o Terminal A e segue para a fase 2 | Porta abre com animação, objetivo muda e pisca, seta amarela aponta o próximo alvo |
| Conclusão | Entra no elevador | Tela de resultado com estrelas, tempo e pontos; em caso de derrota, dica sobre o que causou e "Tentar de novo" |

Onde o jogador podia travar e o que foi feito: não saber a tecla de interação (aviso "[E]" sobre o alvo), não saber para onde ir (seta e texto de objetivo), não entender por que algo está travado (mensagem da IRIS dizendo o que falta).

## 7. Fases

| # | Nome | Novidade | Objetivos |
| --- | --- | --- | --- |
| 1 | Despertar | Tutorial, sem perigos | Cartão, leitor da Porta A, Terminal A, elevador |
| 2 | Blecaute | Escuridão e radiação | 3 células, gerador, Terminal B, elevador de carga |
| 3 | Protocolo Vermelho | Lasers e drones | Terminal B, código no cofre, Terminal C, saída |
| 4 | Gravidade Zero | Inércia e destroços | 2 núcleos, estabilizador, Terminal D, passagem |
| 5 | Contagem Final | Contagem e tudo junto | 2 células, gerador auxiliar, chave no túnel, Terminal F, cápsula |

Dificuldade das equações por fase: `x + 2 = 5`, `3x = 12`, `2x + 4 = 10`, `2(x + 3) = 14`, `3(x - 2) = 2x + 1`. Cada terminal sorteia uma de três equações do mesmo nível.

## 8. Interface, áudio e acessibilidade

- **HUD:** fase e setor, objetivo numerado, oxigênio, traje, tempo, pontos e inventário. Na fase 5 o tempo vira contagem regressiva.
- **Ajuda consultável:** tela "Como jogar" no menu, na pausa e pela tecla H.
- **Opções:** volume de música e de efeitos, modo tranquilo, tela cheia, apagar progresso.
- **Modo tranquilo:** oxigênio dura o dobro, danos pela metade, contagem mais lenta.
- **Áudio:** música calma de exploração, música tensa na fase final e 16 efeitos (passos, coleta, porta, energia, dano, alarme de oxigênio baixo, vitória, derrota e outros).
- **Progresso salvo:** fases liberadas, estrelas, recordes e opções.

## 9. Implementação

- **Engine:** Godot 4.7, GDScript, renderizador Compatibilidade (roda em máquinas simples e no navegador).
- **Resolução:** 1280x720, com escala automática.
- **Arquitetura:** `game.gd` guarda estado e regras; três nós só desenham (cenário, HUD, telas); as fases são dados em `level_data.gd`.
- **Testes:** `tests/autotest.gd` verifica que toda fase tem solução e um robô joga as 5 fases com a física real.
- **Como executar:** ver `README.md`.

## 10. Ajustes da versão final

### A partir das orientações da professora

| Ponto de atenção | Antes (V14) | Depois (2.0) |
| --- | --- | --- |
| Tutorial e guia dentro do jogo | Uma linha de controles no topo da tela | Fase 1 inteira é tutorial, com teclas desenhadas e um passo por vez; tela "Como jogar"; dicas da IRIS na primeira vez que cada perigo aparece |
| Jornada intuitiva | Marcador "OBJ" e 8 passos numa tela só | Seta amarela, objetivo numerado que pisca ao mudar, aviso "[E] ação", mensagens dizendo o que falta |
| Fontes | Fonte padrão da engine | Orbitron nos títulos e Rajdhani nos textos |
| História e envolvimento | Só o texto "restaure a energia e escape" | Abertura, conversas antes de cada fase, final, Lia e IRIS como personagens e 5 registros escondidos |
| Efeitos sonoros | Arquivos de som faltando no projeto | 2 músicas e 16 efeitos, com volumes ajustáveis |
| Alma do jogo | Uma sala, um caminho | 5 fases, cada uma com mecânica nova, e a gravidade zero que dá nome ao jogo |

### A partir da ficha técnica da outra equipe (Dia do Analista)

[Preencher com os itens da ficha recebida. Para cada item: o que a equipe observou, o que foi mudado e como testar se resolveu.]

| Observação da ficha | Ajuste feito | Como conferir |
| --- | --- | --- |
| | | |

### Outras melhorias

- Derrota recomeça só a fase atual e mostra uma dica ligada ao que causou a perda.
- O tempo para durante os terminais, e a alternativa errada fica riscada.
- Estrelas, recordes e seleção de fase para jogar de novo.
- Código separado em arquivos por responsabilidade, com teste automático.

## 11. Créditos

- Engine: Godot Engine (MIT).
- Arte: desenhada por código pela equipe.
- Áudio: sintetizado pela equipe (`tools/gerar_audio.py`).
- Fontes: Orbitron (Matt McInerney) e Rajdhani (Indian Type Foundry), licença SIL OFL.
