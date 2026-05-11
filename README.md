# CityLeader

Jogo de liderança civilizacional em Godot 4. Você é o líder — toma decisões, gerencia recursos e guia sua civilização da Tribo até a Metrópole (ou vê tudo desmoronar).

---

## Como rodar

1. Abra o Godot 4
2. Importe esta pasta como projeto
3. Abra `scenes/Main.tscn` e rode (F5)

---

## Estrutura de arquivos

```
CityLeader/
├── scenes/
│   ├── Main.tscn           ← cena raiz com todos os nós conectados
│   ├── HUD.tscn            ← barras de recursos, histórico, botões
│   ├── DecisionPanel.tscn  ← painel de decisões do jogador
│   ├── EventPopup.tscn     ← popup de eventos
│   ├── GameOverPanel.tscn  ← tela de fim de jogo
│   ├── RainOverlay.tscn    ← chuva com partículas (ativa em enchente)
│   └── Citizen.tscn        ← cidadão com Sprite2D + NavigationAgent2D
│
├── scripts/
│   ├── game_state.gd         ← recursos, eras, game over
│   ├── turn_manager.gd       ← fluxo de turnos, eventos, decisões
│   ├── event_system.gd       ← sorteio ponderado, eventos agendados
│   ├── city_renderer.gd      ← visual da cidade, modo construção, grid
│   ├── building_placement.gd ← sistema de grid para posicionamento
│   ├── citizen.gd            ← estados: IDLE, WALKING, FLEEING, CELEBRATING
│   ├── hud.gd                ← atualiza HUD, histórico de turnos
│   ├── decision_panel.gd     ← exibe e resolve decisões
│   ├── event_popup.gd        ← popup com timer
│   ├── rain_overlay.gd       ← chuva com intensidade dinâmica
│   └── save_manager.gd       ← save/load (em desenvolvimento)
│
└── data/
	├── events.json    ← eventos: seca, enchente, epidemia, mercadores...
	└── decisions.json ← decisões por era: impostos, defesa, epidemia...
```

---

## Loop do jogo

```
Jogador aperta "Próximo Turno"
		↓
TurnManager.next_turn()
		↓
GameState.advance_turn()   ← produção, crescimento, felicidade
		↓
EventSystem.roll_event()   ← evento aleatório ponderado por era
		↓
EventSystem.get_decision() ← decisão para o jogador responder
		↓
Jogador escolhe uma opção
		↓
GameState.apply_effects()  ← consequências aplicadas aos recursos
		↓
HUD + CityRenderer atualizam
		↓
Verifica game over ou avanço de era
```

---

## Progressão de eras

| Era       | Pop. mínima | Prédios adicionados                   |
|-----------|-------------|---------------------------------------|
| Tribo     | 50          | Fogueira, cabanas                     |
| Aldeia    | 200         | Casas, poço, fazendas                 |
| Vila      | 1.000       | Mercado, armazém                      |
| Cidade    | 5.000       | Prefeitura, quartel                   |
| Reino     | 20.000      | Castelo, porto                        |
| Metrópole | 100.000     | Torres, fábrica                       |

A cidade é construída de forma acumulativa — cada era adiciona ao que já existe. Prédios colocados pelo jogador persistem entre eras.

---

## Modo construção

O jogador pode construir prédios extras usando ouro. O sistema usa um grid de 32×32px para posicionamento.

Buildáveis disponíveis:
- **Posto** — +saúde por turno, reduz dano de epidemia
- **Torre** — +lealdade por turno, reduz risco de golpe
- **Base** — +comida, +água, +ouro e +armazenamento

Controles no modo construção:
- `Clique esquerdo` — colocar prédio
- `TAB` — trocar tipo de prédio
- `ESC` ou `Clique direito` — sair do modo construção

---

## Condições de game over

- População chega a 0
- Lealdade chega a 0 (golpe de estado)
- Água chega a 0 com mais de 10 habitantes

---

## O que falta / próximos passos

- [ ] Save/load completo (`save_manager.gd` precisa de `get_save_data` / `load_save_data` em `game_state.gd`)
- [ ] Enchente nunca termina — falta evento `flood_ends`
- [ ] Decisões aparecem todo turno sem cooldown
- [ ] Expansão do mapa por era (fundação já existe em `building_placement.gd`)
- [ ] Remoção de cidadãos quando população cai
