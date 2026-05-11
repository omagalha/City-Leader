# CityLeader — Estrutura Base

Jogo de liderança civilizacional: você é o líder, toma decisões,
a cidade evolui (ou colapsa) pelas suas escolhas.

---

## Estrutura de arquivos

```
CityLeader/
├── scenes/
│   ├── Main.tscn          ← cena raiz (crie no Godot)
│   ├── City.tscn          ← cidade visual com bonequinhos
│   ├── HUD.tscn           ← métricas (população, água, ouro...)
│   ├── DecisionPanel.tscn ← painel de decisões
│   └── EventPopup.tscn    ← popup de eventos
│
├── scripts/
│   ├── game_state.gd      ← cérebro: recursos, eras, game over
│   ├── turn_manager.gd    ← fluxo: avança tempo, dispara decisões
│   ├── event_system.gd    ← sorteia eventos e decisões por era
│   ├── city_renderer.gd   ← visual da cidade, prédios, cidadãos
│   └── citizen.gd         ← bonequinho com NavigationAgent2D
│
└── data/
	├── events.json        ← banco de eventos (seca, enchente, etc)
	└── decisions.json     ← banco de decisões por era
```

---

## Como montar no Godot 4

### 1. Criar o projeto
- Abra o Godot 4
- Novo Projeto → "CityLeader" → 2D
- Copie todos os arquivos desta pasta para dentro do projeto

### 2. Cena Main.tscn
Crie uma cena com esta hierarquia de nós:
```
Node (Main)
├── GameState      [script: game_state.gd]  [group: "game_state"]
├── TurnManager    [script: turn_manager.gd]
├── EventSystem    [script: event_system.gd]
├── CityRenderer   [script: city_renderer.gd] [group: "city_renderer"]
│   └── NavigationRegion2D  ← define onde cidadãos podem andar
├── HUD            ← UI de métricas
├── DecisionPanel  ← painel de decisões (oculto por padrão)
└── EventPopup     ← popup de eventos (oculto por padrão)
```

### 3. Plugin recomendado
Instale o **LimboAI** para comportamentos mais ricos nos cidadãos:
https://github.com/limbonaut/limboai

### 4. Assets pixel art gratuitos
- https://kenney.nl/assets (CC0, sem créditos necessários)
- Busca por: "tiny town", "bit dungeon", "medieval"

---

## Loop do jogo

```
Jogador aperta "Próximo Turno"
		↓
TurnManager.next_turn()
		↓
GameState.advance_turn()   ← recursos e população mudam
		↓
EventSystem.roll_event()   ← evento aleatório (seca, mercadores...)
		↓
EventSystem.get_decision() ← decisão para o jogador
		↓
Jogador escolhe uma opção
		↓
GameState.apply_effects()  ← consequências aplicadas
		↓
CityRenderer atualiza visual
		↓
Verifica game over ou avanço de era
```

---

## Progressão de eras

| Era        | Pop. mínima | O que muda                            |
|------------|-------------|---------------------------------------|
| Tribo      | 50          | Fogueira, tendas, 5 cidadãos          |
| Aldeia     | 200         | Casas, poço, fazendas                 |
| Vila       | 1.000       | Mercado, igreja, armazém              |
| Cidade     | 5.000       | Prefeitura, aqueduto, quartel         |
| Reino      | 20.000      | Castelo, catedral, porto              |
| Metrópole  | 100.000     | Arranha-céus, fábricas, estação       |

---

## Próximos passos sugeridos

- [ ] Criar HUD.tscn com barras de recursos
- [ ] Criar DecisionPanel.tscn com os botões de opção
- [ ] Criar EventPopup.tscn com animação de entrada
- [ ] Criar Citizen.tscn com AnimatedSprite2D + NavigationAgent2D
- [ ] Importar assets Kenney e substituir os placeholders
- [ ] Adicionar mais eventos e decisões nos JSONs
- [ ] Sistema de conquistas/marcos históricos
