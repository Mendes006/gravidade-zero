# Gravidade Zero

Jogo 2D de exploração e enigmas feito na Godot 4. Você é Lia Costa, engenheira da estação orbital AURORA-7. Uma chuva de meteoros derrubou a energia e o ar está vazando: atravesse cinco setores, resolva as equações dos terminais e chegue à cápsula de fuga antes que o oxigênio acabe.

Versão final (N3) do projeto do PAC Jogos Digitais, Engenharia de Software.

**Equipe:** Maicon Mendes, Caue Pereire e Matheus Correia de Oliveira.

![Menu](docs/capturas/menu.png)

| Fase 2: Blecaute | Fase 4: Gravidade Zero |
| --- | --- |
| ![Fase 2](docs/capturas/fase2_blecaute.png) | ![Fase 4](docs/capturas/fase4_gravidade_zero.png) |

## Jogar sem instalar nada

- **Navegador (recomendado):** jogue em **https://mendes006.github.io/gravidade-zero/** (Chrome, Edge ou Firefox) e clique na tela para liberar o som.
- **Windows:** baixe [GravidadeZero_Windows.zip](https://mendes006.github.io/gravidade-zero/GravidadeZero_Windows.zip), extraia e abra `GravidadeZero.exe`. Se o Windows mostrar "O Windows protegeu o computador", clique em "Mais informações" e em "Executar assim mesmo". Se ele bloquear o arquivo de vez, use a versão do navegador.


## Como executar pelo código-fonte

Você precisa da **Godot 4.7** (versão padrão, sem .NET): <https://godotengine.org/download>

1. Baixe ou clone este repositório.
2. Abra a Godot, clique em **Importar** e escolha o arquivo `project.godot`.
3. Aperte **F5** para jogar.

Pela linha de comando, na pasta do projeto:

```bash
godot --path .
```

No Windows também dá para usar o `JOGAR.bat`, que procura a Godot na pasta `ferramentas/godot` ao lado do projeto.

## Como jogar

| Tecla | Ação |
| --- | --- |
| W A S D ou setas | Andar (sem gravidade: dar impulso) |
| Shift | Correr (sem gravidade: frear com as botas magnéticas) |
| E | Interagir com terminais, leitores, geradores e saídas |
| 1, 2, 3 | Responder a equação do terminal (também setas + Enter ou mouse) |
| P ou Esc | Pausar, reiniciar a fase, abrir opções |
| H | Ajuda durante a fase |
| F11 | Tela cheia |

- A **seta amarela** sempre aponta para o próximo objetivo, e o objetivo fica escrito no topo da tela.
- Perto de qualquer aparelho aparece o aviso **[E] + ação**.
- O **oxigênio** (barra verde) cai com o tempo. Cilindros verdes recarregam 30%.
- Radiação, lasers acesos, drones e destroços tiram oxigênio. Errar uma equação também.
- Enquanto um terminal está aberto, o tempo fica parado: dá para pensar com calma.
- Se o oxigênio acabar, você recomeça só a fase atual.

## As cinco fases

| # | Fase | Setor | O que ela ensina |
| --- | --- | --- | --- |
| 1 | Despertar | Módulo de Alojamento | Tutorial: andar, correr, coletar, interagir, primeiro terminal |
| 2 | Blecaute | Setor de Energia | Escuridão com lanterna, 3 células, radiação, gerador |
| 3 | Protocolo Vermelho | Setor de Segurança | Lasers que piscam, drones em patrulha, código de escape |
| 4 | Gravidade Zero | Hangar Principal | Movimento com inércia, freio magnético, destroços |
| 5 | Contagem Final | Núcleo do Reator | Contagem regressiva com todas as mecânicas juntas |

As equações ficam mais difíceis a cada fase (de `x + 2 = 5` até `3(x - 2) = 2x + 1`) e cada terminal sorteia uma entre três, então jogar de novo não repete as respostas.

Cada fase dá de 1 a 3 estrelas. Três estrelas: terminar com 50% de oxigênio, sem errar equações e com no máximo 1 dano.

## Opções e acessibilidade

- Volume da música e dos efeitos separados.
- **Modo tranquilo**: o oxigênio dura o dobro, os danos caem pela metade e a contagem final anda mais devagar.
- Perigos usam cor, forma e animação ao mesmo tempo (borda tracejada, símbolo, pulso), não só a cor.
- O progresso (fases liberadas, estrelas, recordes e opções) é salvo automaticamente.

## Estrutura do projeto

```
gravidade_zero/
  project.godot          configuração (1280x720, renderizador Compatibilidade)
  main.tscn              cena única: Game + World + Hud + Screens + Audio
  scripts/
    game.gd              estado e regras do jogo (não desenha nada)
    level_data.gd        dados das 5 fases, equações e textos da história
    world_view.gd        desenha espaço, estação, objetos e jogador
    hud_view.gd          desenha objetivo, barras, falas, tutorial e terminal
    screens_view.gd      desenha menu, ajuda, opções, história e resultados
    draw_kit.gd          fontes, painéis, teclas e ícones compartilhados
    palette.gd           paleta de cores e o significado de cada cor
    audio_manager.gd     músicas, efeitos e canais de volume
    save_data.gd         progresso e opções em user://gravidade_zero.cfg
  assets/audio/          2 músicas e 16 efeitos (.wav)
  assets/fonts/          Orbitron e Rajdhani (com as licenças OFL)
  tests/autotest.gd      teste automático das fases e telas
  tools/gerar_audio.py   gera todos os sons por síntese
  docs/GDD.md            Game Design Document atualizado
```

Para criar uma fase nova, adicione uma função em `scripts/level_data.gd` e inclua na lista de `all()`. As fases são só dados (salas, portas, itens, aparelhos, perigos e objetivos).

## Testes

```bash
godot --headless --path . -- --autotest          # verifica as 5 fases e todas as telas
godot --headless --path . -- --autotest --bot    # um robô joga as 5 fases de verdade
godot --path . -- --autotest --shots=capturas    # salva capturas de cada tela
```

O teste confere que todo objetivo e todo item são alcançáveis, que a tecla E acha o aparelho certo, que resposta errada é punida e que cada fase termina na saída.

## Gerar o executável e a versão web

Com os templates de exportação da Godot 4.7 instalados (Editor > Gerenciar Modelos de Exportação), na pasta do projeto:

```bash
godot --headless --path . --export-release "Windows Desktop" ../entrega_n3/windows/GravidadeZero.exe
godot --headless --path . --export-release "Web" ../entrega_n3/web/index.html
```

As configurações ficam em `export_presets.cfg`. A versão web é exportada sem threads, então funciona em hospedagens simples como GitHub Pages e itch.io.

## Créditos e licenças

- **Equipe:** Maicon Mendes, Caue Pereire e Matheus Correia de Oliveira.
- **Engine:** Godot Engine 4.7 (MIT).
- **Arte:** desenhada por código (formas vetoriais 2D), sem imagens de terceiros.
- **Áudio:** músicas e efeitos sintetizados pela equipe com `tools/gerar_audio.py`.
- **Fontes:** Orbitron (Matt McInerney) e Rajdhani (Indian Type Foundry), ambas SIL Open Font License. Textos das licenças em `assets/fonts/`.
