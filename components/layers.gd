class_name Layers
## Camadas de física do projeto (os mesmos nomes estão em
## Project Settings → Layer Names → 2D Physics).
##
##  1 Mundo           chão, paredes, plataformas
##  2 Player          corpo do esqueleto
##  3 Inimigos        corpo dos inimigos
##  4 PlayerHurtbox   onde o esqueleto pode ser atingido
##  5 EnemyHurtbox    onde inimigos/objetos podem ser atingidos (boneco, cruz, espinhos p/ pogo)

const WORLD := 1
const PLAYER := 2
const ENEMY := 3
const PLAYER_HURTBOX := 4
const ENEMY_HURTBOX := 5


## Converte o número da camada (1..32) no bit usado por collision_layer/mask.
static func bit(layer: int) -> int:
	return 1 << (layer - 1)
