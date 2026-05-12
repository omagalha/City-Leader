# 🏙️ CityLeader

> *Da fogueira à metrópole — cada decisão molda o destino da sua civilização.*

**CityLeader** é um jogo de simulação e liderança civilizacional em Godot 4.
Você não constrói — você **governa**. Tome decisões, gerencie recursos, lide com crises e veja sua civilização crescer (ou ruir) em tempo real.

---

## 🎮 Visão do Jogo

A ideia central é uma mistura de:

- **Cities Skylines** — cidade viva, cidadãos se movendo, construções surgindo, você observa e intervém
- **Crusader Kings** — decisões com consequências duradouras, facções, traições, legado
- **Reigns** — cada escolha tem peso, nada é neutro

Você começa como líder de uma pequena tribo. Ninguém te pergunta se quer ser rei — você simplesmente é o mais forte. A partir daí, cada turno traz eventos, crises e decisões que moldam o futuro da sua civilização.

**Não é um jogo de cliques.** A cidade respira sozinha. Você assiste, intervém quando necessário, e convive com as consequências do que escolheu — ou deixou de escolher.

---

## 🗺️ Progressão de Eras

| Era | Pop. mínima | O que muda |
|---|---|---|
| 🔥 Tribo | 50 | Fogueira, cabanas, sobrevivência básica |
| 🏡 Aldeia | 200 | Casas, poço, primeiras fazendas |
| 🏘️ Vila | 1.000 | Mercado, armazém, comércio |
| 🏛️ Cidade | 5.000 | Prefeitura, aqueduto, impostos |
| 👑 Reino | 20.000 | Castelo, porto, diplomacia |
| 🌆 Metrópole | 100.000 | Torres, fábricas, política complexa |

Cada era adiciona prédios novos com **animação de construção** — andaime, trabalhadores ao redor, e o prédio surgindo do zero.

---

## ⚙️ Sistemas Implementados

### Recursos
- **Comida** — produzida nas fazendas, consome por habitante por turno
- **Água** — essencial, afetada por secas e enchentes
- **Ouro** — gerado pelos impostos e comércio
- **Felicidade** — cai com impostos altos, sobe com festivais
- **Lealdade** — baixa → risco de golpe de estado
- **Saúde** — afetada por epidemias, melhorada por Postos

### Construção pelo jogador
Três tipos de estruturas compráveis com ouro:
- **Posto** — +saúde por turno, reduz dano de epidemia
- **Torre** — +lealdade por turno, reduz risco de golpe
- **Base** — +comida, +água, +ouro e +armazenamento

### Tempo real com pausas
- **4 velocidades:** Manual, 1×, 2×, 3×
- Pausa automática quando uma decisão é apresentada
- Retoma após o jogador escolher

### Cidadãos vivos
- Cada cidadão tem um **papel** (fazendeiro, comerciante, soldado, etc.)
- Caminham até prédios reais e "trabalham" por alguns segundos
- Reagem ao estado da cidade: fogem em enchente, celebram quando felizes

### Construção automática por era
- Ao avançar de era, prédios novos surgem com animação
- Fase 1: andaime com trabalhadores ao redor
- Fase 2: prédio cresce do chão com easing suave
- Fase 3: flash dourado + partículas de celebração

---

## 📋 Decisões e Eventos

### Decisões (por era)
Cada decisão tem 3 opções com efeitos e consequências encadeadas.
Exemplos:
- Como responder a uma seca
- Aumentar impostos ou cortar gastos
- Apoiar ou suprimir um movimento religioso
- Lançar guerra ou negociar paz

### Eventos automáticos
Disparados com peso e condições por era:
- Seca, enchente, epidemia (com início E fim)
- Colheita abundante, mercadores, novos colonos
- Tentativa de golpe, ataque de bandidos, incêndio
- Inverno rigoroso, nascente descoberta, festival

---

## 🚧 Em Desenvolvimento

- [ ] **Câmera livre** — zoom e pan estilo Cities Skylines
- [ ] **Painel de construção visual** — cards com preview, custo e efeito
- [ ] **Eventos visuais na cidade** — fumaça em prédio, multidão, chuva real
- [ ] **Facções com memória** — grupos que lembram suas decisões passadas
- [ ] **Árvore tecnológica** — desbloqueios por era
- [ ] **Legado intergeracional** — decisões de agora afetam 15 turnos depois
- [ ] **Tela de game over com resumo** — era alcançada, causa, duração
- [ ] **Tutorial guiado** — primeiros 3 turnos roteirizados
- [ ] **Som ambiente por era** — tribal → medieval → moderno
- [ ] **Export pra web** — jogar no navegador

---

## 🗂️ Estrutura do Projeto

```
CityLeader/
├── scenes/
│   ├── Main.tscn               ← cena raiz
│   ├── HUD.tscn                ← recursos, histórico, botões
│   ├── DecisionPanel.tscn      ← painel de decisões
│   ├── EventPopup.tscn         ← popup de eventos
│   ├── GameOverPanel.tscn      ← tela de fim de jogo
│   ├── RainOverlay.tscn        ← chuva com partículas
│   └── Citizen.tscn            ← cidadão com NavigationAgent2D
│
├── scripts/
│   ├── game_state.gd           ← recursos, eras, game over
│   ├── turn_manager.gd         ← tempo real, velocidades, decisões
│   ├── event_system.gd         ← eventos ponderados por era
│   ├── city_renderer.gd        ← visual, prédios, modo construção
│   ├── building_placement.gd   ← grid 32×32 de posicionamento
│   ├── building_construction.gd← animação de construção
│   ├── construction_queue.gd   ← fila de construções por era
│   ├── citizen.gd              ← estados e comportamentos
│   ├── citizen_manager.gd      ← coordena cidadãos e destinos
│   ├── hud.gd                  ← atualiza HUD e histórico
│   ├── decision_panel.gd       ← exibe e resolve decisões
│   ├── event_popup.gd          ← popup com timer
│   ├── rain_overlay.gd         ← chuva dinâmica
│   └── save_manager.gd         ← save/load em JSON
│
└── data/
    ├── events.json             ← banco de eventos
    └── decisions.json          ← banco de decisões por era
```

---

## 🔧 Como Rodar

1. Abra o **Godot 4**
2. Importe esta pasta como projeto
3. Abra `scenes/Main.tscn`
4. Rode com **F5**

**Editor recomendado:** VS Code com extensão `godot-tools`

---

## 📦 Assets Utilizados

- **[Kenney Tiny Town](https://kenney.nl/assets/tiny-town)** — sprites de prédios (CC0)
- **[Kenney Tiny Dungeon](https://kenney.nl/assets/tiny-dungeon)** — sprites extras (CC0)
- **[Kenney Tower Defense](https://kenney.nl/assets/tower-defense-top-down)** — estruturas do jogador (CC0)

---

## 🔗 Referências e Inspirações

| Projeto | Por quê |
|---|---|
| [KenneyNL/Starter-Kit-City-Builder](https://github.com/KenneyNL/Starter-Kit-City-Builder) | Painel de construção e estrutura base |
| [limbonaut/limboai](https://github.com/limbonaut/limboai) | Behavior trees para cidadãos |
| [cng6sk/Godot-TopDown-Camera2d](https://github.com/cng6sk/Godot-TopDown-Camera2d) | Câmera top-down com zoom e pan |
| [baiduwen3/ProCam2D](https://github.com/baiduwen3/ProCam2D_Godot4.x) | Screen shake em eventos dramáticos |
| [Citybound](https://github.com/citybound/citybound) | Referência arquitetural de simulação |
| [micropolisJS](https://github.com/graememcc/micropolisJS) | SimCity original como referência de design |

---

## 🤝 Contribuição

Projeto pessoal em desenvolvimento ativo. Issues e sugestões são bem-vindas.

---

*Feito com Godot 4 + GDScript*