# Battle Royale — ciclo de partida

## Objetivo

Añadir un modo separado del entrenamiento y del survival persistente que reutilice el mapa, personajes, armas, saqueo, inventario y transporte ENet existentes.

## Flujo

1. **Lobby central**: los jugadores aparecen en una zona segura y no reciben daño. Se muestra el número de participantes y una cuenta atrás de 120 segundos.
2. **Inicio**: al terminar la cuenta atrás, cada jugador vivo recibe una posición aleatoria válida dentro del mapa y comienza la partida.
3. **Zona segura**: el círculo comienza cubriendo el mapa y se reduce por fases durante la partida. El HUD muestra centro, radio y tiempo para la siguiente fase.
4. **Fuera de zona**: los jugadores fuera del círculo reciben daño periódico del entorno. El servidor aplica el daño; el cliente solo muestra el estado recibido.
5. **Fin**: la partida termina cuando queda un jugador vivo o se agota el temporizador de la ronda.
6. **Reinicio**: se anuncia el ganador, se limpia el estado temporal de la ronda y todos vuelven al lobby para iniciar otra cuenta atrás de 120 segundos.

## Alcance de la primera entrega

- Máximo actual de 16 jugadores.
- Sin matchmaking, escuadrones, progreso persistente ni mapa nuevo.
- El servidor dedicado conserva la autoridad sobre lobby, círculo, daño, muertes y reinicio.
- El entrenamiento y el survival normal conservan su comportamiento actual.

## Criterios de aceptación

- Dos clientes conectados pueden permanecer en lobby y ver la cuenta atrás.
- Al iniciar, ambos reciben posiciones distintas y el HUD muestra el círculo.
- Un jugador fuera del círculo pierde vida en el servidor y el otro cliente recibe el cambio.
- La muerte no permite reaparecer durante la ronda.
- Al quedar un superviviente, aparece el ganador y ambos clientes regresan al lobby.
- El servidor puede iniciar una segunda ronda sin reiniciarse.

