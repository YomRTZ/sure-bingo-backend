# Room Service Folder and File Structure

The following structure represents the `room-service` database migration and recommended service layout.

```text
newbingo/
|-- docker-compose.yml
|-- infra/
|   `-- postgres/
|       `-- create-databases.sh
`-- services/
    `-- room-service/
        |-- Dockerfile
        |-- package.json
        |-- migration/
        |   `-- 001_init.sql
        `-- src/
            |-- index.js
            |-- config/
            |   `-- database.js
            |-- domain/
            |   |-- Room.js
            |   `-- RoomSession.js
            |-- interfaces/
            |   |-- http/
            |   |   |-- roomRoutes.js
            |   |   `-- roomController.js
            |   `-- validators/
            |       `-- roomValidator.js
            |-- repositories/
            |   |-- roomRepository.js
            |   `-- roomSessionRepository.js
            |-- services/
            |   `-- roomService.js
            `-- use-cases/
                |-- createRoom.js
                |-- getRooms.js
                |-- getRoomById.js
                |-- updateRoom.js
                |-- deactivateRoom.js
                |-- createRoomSession.js
                |-- updateRoomSessionStatus.js
                `-- getRoomSessions.js
```

## Migration File

`services/room-service/migration/001_init.sql`

```sql
CREATE TABLE rooms (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    stake_amount DECIMAL(10, 2) NOT NULL,
    commission_percent DECIMAL(5, 2) DEFAULT 20.00,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE room_sessions (
    id SERIAL PRIMARY KEY,
    room_id INT REFERENCES rooms(id),
    status VARCHAR(20) DEFAULT 'OPEN',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## Database Table Mapping

| Table | Domain file | Repository file | Responsibility |
| --- | --- | --- | --- |
| `rooms` | `domain/Room.js` | `repositories/roomRepository.js` | Store bingo room settings and active state |
| `room_sessions` | `domain/RoomSession.js` | `repositories/roomSessionRepository.js` | Track each session created for a room |

## File Responsibilities

- `src/index.js`: Starts the room service HTTP server.
- `src/config/database.js`: Creates and exports the PostgreSQL database connection.
- `src/domain/`: Defines room and room-session entities and business rules.
- `src/interfaces/http/`: Handles HTTP routes and request/response logic.
- `src/interfaces/validators/`: Validates incoming room and session requests.
- `src/repositories/`: Performs database queries for rooms and room sessions.
- `src/services/`: Coordinates room-related business operations.
- `src/use-cases/`: Contains application operations such as creating rooms and updating session statuses.

## Room Session Statuses

The `room_sessions.status` column supports:

- `OPEN`: The session is accepting players.
- `LOCKED`: The session is closed to new players.
- `COMPLETED`: The session has finished.
