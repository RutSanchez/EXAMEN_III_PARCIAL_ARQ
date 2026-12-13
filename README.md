# Examen práctico – Tercer parcial
## Arquitectura de Computadoras

Aplicación segmentada, escalable y monitoreada mediante Docker Compose. El proyecto implementa un proxy Nginx con balanceo de carga, una API Flask con tres réplicas, Redis aislado en una red interna y monitoreo de disponibilidad con Uptime Kuma.

## Grupo

- **Número de grupo:** N° 1
- **Integrantes:**
  - [Rut Nohemi Sanchez Garcia - 202010060043]
  

## Video de la demostración

[Video de demostración (2 a 3 minutos)](https://drive.google.com/file/d/1vItSUDFVkwsLvQb917UeTv3YoPuMcK7f/view?usp=sharing)

## Arquitectura

```mermaid
flowchart LR
    U[Usuario / curl] -->|"8010:80"| P

    subgraph DMZ["Red DMZ - bridge - 172.1.20.0/24"]
        P[Proxy Nginx]
        M["Monitor - Uptime Kuma - 3011:3001"]
        C[Cliente Netshoot]
    end

    subgraph INT["Red interna - internal: true - 172.1.10.0/24"]
        A1[API réplica 1]
        A2[API réplica 2]
        A3[API réplica 3]
        R[(Redis con contraseña)]
    end

    P --> A1
    P --> A2
    P --> A3

    A1 --> R
    A2 --> R
    A3 --> R

    M -.->|Monitorea| P
```

### Servicios y puertos

| Servicio | Imagen | Redes | Puertos publicados |
|---|---|---|---|
| proxy | nginx:1.28 | DMZ e interna | 8010:80 |
| api (3 réplicas) | Build ./api (Flask) | Interna | Ninguno |
| redis | redis:7 | Interna | Ninguno |
| monitor | louislam/uptime-kuma | DMZ | 3011:3001 |
| cliente | nicolaka/netshoot | DMZ | Ninguno |

## Cómo levantar el proyecto desde cero

Clonar el repositorio:

```powershell
git clone URL_DEL_REPOSITORIO
cd EXAMEN_III_PARCIAL_ARQ
```

Crear el archivo de variables de entorno:

```powershell
Copy-Item .env.example .env
```

Editar `.env` y establecer la contraseña de Redis. No compartir ni subir este archivo al repositorio.

Construir y levantar los servicios:

```powershell
docker compose up -d --build --scale api=3
```

Comprobar los servicios:

```powershell
docker compose ps
```

Probar la API mediante el proxy:

```powershell
curl.exe -i http://localhost:8010
```

Acceder a Uptime Kuma:

```text
http://localhost:3011
```

El monitor HTTP está configurado para supervisar:

```text
http://proxy/
```

Para detener los servicios:

```powershell
docker compose down
```

## Evidencias

### 1. Servicios en ejecución

**Comando:**

```powershell
docker compose ps
```

![Evidencia 1 - Servicios saludables](evidencias/01-servicios-saludables.png)

**Explicación:** Se comprueba que los servicios estén activos. Las tres réplicas de la API y Redis aparecen saludables mediante sus comprobaciones de estado (HEALTHCHECK). Nginx, Uptime Kuma y Netshoot también están activos. Solamente el proxy y el monitor publican puertos en el host.

### 2. Balanceo de carga y contador compartido de Redis

**Comando:**

```powershell
1..6 | ForEach-Object {
    Write-Host "`nSolicitud $_"
    curl.exe -s http://localhost:8010
}
```

![Evidencia 2 - Balanceo y Redis](evidencias/02-balanceo-redis.png)

**Explicación:** Se realizaron seis solicitudes al proxy Nginx. Las respuestas muestran los identificadores de las tres réplicas de la API, demostrando la distribución de las solicitudes. El contador de visitas aumenta consecutivamente de 24 a 29, lo que demuestra que Redis mantiene un contador compartido entre las diferentes réplicas.

### 3. Tolerancia a fallos

**Comandos:**

```powershell
docker stop examen_iii_parcial_arq-api-1
curl.exe -i http://localhost:8010
```

![Evidencia 3 - Tolerancia a fallos](evidencias/03-tolerancia-a-fallos.png)

**Explicación:** Se detuvo una de las tres réplicas de la API y se comprobó que Nginx continuara atendiendo solicitudes mediante las dos réplicas restantes. El servicio permaneció disponible y Redis conservó el contador compartido.

### 4. Caída total de la API

**Comandos:**

```powershell
docker compose stop api
curl.exe -i http://localhost:8010
```

![Evidencia 4 - Caída total 502](evidencias/04-caida-total-502.png)

**Explicación:** Se detuvieron las tres réplicas de la API. El proxy Nginx permaneció activo, pero no tenía servidores de aplicación disponibles. La respuesta obtenida fue HTTP 502 Bad Gateway, acompañada del mensaje JSON `API no disponible`.

### 5. Aislamiento de redes

**Comandos:**

```powershell
docker compose exec cliente ping -c 2 redis
docker compose exec cliente curl -i http://proxy/
```

![Evidencia 5 - Aislamiento de redes](evidencias/05-aislamiento-redes.png)

**Explicación:** Se comprobó que el contenedor Netshoot, conectado únicamente a la DMZ, no podía resolver el nombre del servicio Redis, ubicado en la red interna. Sin embargo, sí pudo acceder al proxy Nginx y obtuvo una respuesta HTTP 200 OK. Esto demuestra la segmentación de las redes.

### 6. API ejecutándose sin privilegios de root

**Comando:**

```powershell
docker exec examen_iii_parcial_arq-api-1 id
```

![Evidencia 6 - API sin root](evidencias/06-api-no-root.png)

**Explicación:** Se verificó que la API se ejecuta con el usuario `appuser`, cuyo UID es 1001. Al ser diferente de 0, se confirma que el proceso no se ejecuta como root y aplica el principio de mínimo privilegio.

### 7. Límites de recursos

**Comando:**

```powershell
docker inspect examen_iii_parcial_arq-api-1 --format "CPU NanoCpus: {{.HostConfig.NanoCpus}} | Memoria bytes: {{.HostConfig.Memory}}"
```

![Evidencia 7 - Límites de recursos](evidencias/07-limites-recursos.png)

**Explicación:** Se verificaron los límites configurados para la API mediante Docker Inspect. Los resultados confirman una asignación máxima de 0.5 CPU (`500000000` NanoCpus) y 256 MiB de memoria (`268435456` bytes) para la réplica examinada.

### 8. Monitoreo con Uptime Kuma

![Evidencia 8 - Uptime Kuma](evidencias/08-uptime-kuma.png)

**Explicación:** Se configuró Uptime Kuma para supervisar la API mediante el proxy Nginx utilizando la dirección interna `http://proxy/`. El monitor presentó estado ARRIBA (UP), respuesta HTTP 200 OK y disponibilidad del 100 %.

### 9. Configuración segura de credenciales

**Comando de verificación:**

```powershell
$config = docker compose config --format json | ConvertFrom-Json

[PSCustomObject]@{
    API_Tiene_Clave = -not [string]::IsNullOrWhiteSpace($config.services.api.environment.REDIS_PASSWORD)
    Redis_Tiene_Clave = -not [string]::IsNullOrWhiteSpace($config.services.redis.environment.REDIS_PASSWORD)
    Redis_Sin_Puertos_Publicados = -not $config.services.redis.ports
}
```

![Evidencia 9 - Configuración segura](evidencias/09-configuracion-segura.png)

**Explicación:** Se comprobó que la API y Redis reciben la contraseña mediante la variable de entorno `REDIS_PASSWORD`. También se verificó que Redis no publica puertos en el host. El archivo `.env` está excluido del control de versiones mediante `.gitignore`, mientras que `.env.example` proporciona una plantilla sin credenciales reales.

## ¿IaaS, PaaS o SaaS?

Este proyecto corresponde al modelo **IaaS (Infrastructure as a Service)** si se despliega sobre una máquina virtual en la nube.

El proveedor proporciona la infraestructura virtualizada, como có