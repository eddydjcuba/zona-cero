# Battle Royale — ciclo de partida

**Estado de partida en la alfa 1.5** · Diseño pendiente de implementación. [Contratos de M13](plan/M13.md) · [Cola de trabajo](plan/PLAN.md#cola). El desarrollo comienza tras cerrar la beta de Survival en PC.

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

## Parámetros de ensayo

Los 120 segundos y el regreso automático al lobby son parte del diseño. Los demás valores son propuestas iniciales para que los ensayos se puedan repetir. Reajustarlos antes del cierre con evidencia de juego.

- El primer participante inicia el reloj. Si al llegar a cero hay una sola persona, esperar ahí hasta reunir dos. Un lobby vacío vuelve a 120. Una incorporación no reinicia la espera del resto.
- Al comenzar, limpiar equipo y repartir posiciones válidas sin armas, con acceso a suministros. No introducir los bots humanos del entrenamiento en la clasificación. Se propone empezar sin infectados para medir el círculo y los duelos.
- Llegada tardía o eliminación lleva a espera sin acceso táctico. Una desconexión mantiene el cuerpo vulnerable durante 15 s. Al vencer el plazo, se elimina si sigue ausente. Volver antes solo recupera la vida que todavía exista.
- Primer ensayo sobre 128 × 128 m, centro (64, 64), radio inicial 91 m. Si cambia el mapa, recalcular la distancia a la esquina más lejana y redondear hacia arriba. Verificar centros transitables y círculos interiores antes de iniciar.

| Tiempo de ronda | Radio al final | Daño por segundo fuera |
| --- | --- | --- |
| 0–60 s | Radio inicial constante | 0 |
| 60–150 s | 45 m | 1 |
| 150–240 s | 22 m | 3 |
| 240–330 s | 8 m | 5 |
| 330–360 s | 1 m | 10 |

Interpolar centro y radio durante cada reducción. El desplazamiento entre centros no puede superar la reducción de radio. El borde pertenece al interior. Resolver daño por tiempo efectivo fuera en el servidor. Final inmediato si tras un paso queda una persona. Cero supervivientes produce empate. Al llegar a 360 s con varias vidas, gana quien tiene más salud restante y, si persiste igualdad, declarar empate compartido. Mostrar resultado 10 s y volver a crear el lobby. Si todos se van, cancelar la ronda y restablecer el lobby vacío.

