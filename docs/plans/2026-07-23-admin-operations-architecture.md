# SACDIA Admin iOS Operations Architecture Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Construir una base nativa, adaptable y reutilizable para CRUDs, validaciones y revisiones administrativas en iPhone y iPad sin copiar las tablas y modales del panel web.

**Architecture:** La aplicación usará vertical slices por feature sobre una infraestructura compartida pequeña: networking tipado, sesión, autorización, caché de lectura y componentes operativos. La lógica y los contratos permanecen por dominio; no se creará un “motor CRUD universal” que oculte diferencias de permisos, estados o validaciones.

**Tech Stack:** Swift 6.2, SwiftUI, Observation, URLSession, Swift Testing, XCTest UI, Keychain Services y almacenamiento de archivos protegido por iOS. Sin dependencias externas en esta etapa.

---

## 1. Baseline verificada

- El panel web separa API, schema, acciones, permisos y presentación.
- Los CRUDs actuales combinan listado, búsqueda, paginación, formulario, validación, permisos y confirmación destructiva.
- Las revisiones no son CRUDs: son workflows con estado, evidencia, comentarios, permisos e historial.
- `POST /api/v1/auth/login` y `POST /api/v1/auth/password/reset-request` están publicados.
- Si el login devuelve `mfa_pending`, TOTP forma parte obligatoria del inicio de sesión porque el resto de las rutas protegidas rechaza el token AAL1.
- No existe `/api/v1/auth/admin/*` publicado. La app iOS consume el contrato común de autenticación que ya usan el panel web y Flutter.
- Las mutaciones serán estrictamente online. La experiencia offline se limita a lecturas previamente cacheadas y claramente marcadas como desactualizadas.

## 2. Mobile design checkpoint

**Platform:** iOS universal: iPhone + iPad.

**Framework:** SwiftUI nativo.

**References applied:**

- `apple-design`
- `emil-design-eng`
- `mobile-design/mobile-design-thinking.md`
- `mobile-design/platform-ios.md`
- `mobile-design/touch-psychology.md`
- `mobile-design/mobile-navigation.md`
- `mobile-design/mobile-typography.md`
- `mobile-design/mobile-color-system.md`
- `mobile-design/mobile-performance.md`
- `mobile-design/mobile-backend.md`
- `mobile-design/mobile-testing.md`
- `mobile-design/mobile-debugging.md`

**Principles:**

1. Navegación y controles nativos antes que imitaciones del dashboard web.
2. Feedback inmediato y motion funcional, interrumpible y sobrio.
3. Validación local para ayudar; backend como autoridad final.

**Anti-patterns avoided:**

1. Tablas web comprimidas dentro de una pantalla pequeña.
2. Un CRUD genérico basado en diccionarios, campos dinámicos o type erasure.
3. Acciones de aprobación o eliminación disponibles únicamente mediante swipe.
4. Optimistic updates para decisiones irreversibles.
5. Tokens o datos sensibles almacenados en `UserDefaults`.

## 3. Decisiones arquitectónicas

| Decisión | Elegido | Alternativa descartada | Tradeoff aceptado |
| --- | --- | --- | --- |
| Organización | Vertical slices por feature | Clean Architecture completa por cada entidad | Menos abstracción inicial; se extrae solo lo repetido |
| Navegación | `TabView(.sidebarAdaptable)` + stacks/list-detail | Sidebar custom o drawer web | Dependencia consciente de iOS 18 |
| iPad | Sidebar + lista + detalle cuando el dominio lo justifique | Duplicar la UI del iPhone | Más composición adaptativa, mejor productividad |
| Estado | `@Observable` stores locales en `@MainActor` | Store global único | Coordinación explícita entre features |
| Networking | `APIClient` actor + endpoints tipados | Cliente genérico con `[String: Any]` | Más tipos y archivos, menos errores runtime |
| Caché | JSON tipado, acotado y protegido por política | SwiftData universal para toda respuesta | Menos queries offline, menor duplicación del modelo API |
| Autorización | Permisos efectivos del backend | Gating por nombre de rol | La UI sigue necesitando manejar `403` |
| CRUD | Primitivas compartidas + repositories por feature | “CRUD engine” universal | Algo de repetición intencional protege reglas del dominio |
| Review | Workflow explícito por feature | Reutilizar formulario CRUD | Más código específico, mejor trazabilidad y seguridad |
| Motion | Transiciones nativas y feedback puntual | Animar cada cambio de estado | Menos espectáculo, mayor velocidad percibida |

### Revisit triggers

- Extraer un protocolo CRUD más fuerte solo después de implementar tres recursos y comprobar repetición real.
- Adoptar SwiftData únicamente si aparece un requisito de consulta offline estructurada.
- Añadir una librería de snapshots o networking solo si XCTest/URLSession dejan un problema comprobable.
- Añadir mutaciones offline únicamente con idempotencia, cola persistente y resolución de conflictos aprobadas en el backend.

## 4. Estructura objetivo

```text
SACDIAAdmin/
├── App/
│   ├── SACDIAAdminApp.swift
│   ├── AppContainer.swift
│   ├── AppShellView.swift
│   ├── AppSession.swift
│   └── AppRoute.swift
├── Core/
│   ├── Authorization/
│   │   ├── Permission.swift
│   │   ├── AuthorizationContext.swift
│   │   └── AuthorizedAction.swift
│   ├── DesignSystem/
│   │   ├── DesignTokens.swift
│   │   ├── MotionTokens.swift
│   │   ├── StatusStyle.swift
│   │   └── Components/
│   │       ├── AsyncContentView.swift
│   │       ├── EmptyStateView.swift
│   │       ├── FieldErrorView.swift
│   │       ├── OfflineBanner.swift
│   │       ├── OperationToolbar.swift
│   │       ├── ReviewActionBar.swift
│   │       └── StatusBadge.swift
│   ├── Networking/
│   │   ├── APIClient.swift
│   │   ├── APIEndpoint.swift
│   │   ├── APIEnvelope.swift
│   │   ├── APIError.swift
│   │   ├── FieldViolation.swift
│   │   ├── Page.swift
│   │   └── SessionCoordinator.swift
│   ├── Operations/
│   │   ├── LoadState.swift
│   │   ├── MutationState.swift
│   │   ├── ListQuery.swift
│   │   ├── FormIssue.swift
│   │   └── CachedValue.swift
│   ├── Persistence/
│   │   ├── CachePolicy.swift
│   │   ├── ReadCache.swift
│   │   └── KeychainSessionStore.swift
│   └── Support/
│       ├── Clock.swift
│       └── Logger.swift
├── Features/
│   ├── Authentication/
│   │   ├── Models/
│   │   ├── Data/
│   │   ├── Stores/
│   │   └── Views/
│   ├── Dashboard/
│   ├── Management/
│   │   └── ManagementHomeView.swift
│   ├── Countries/
│   │   ├── Models/
│   │   ├── Data/
│   │   ├── Validation/
│   │   ├── Stores/
│   │   └── Views/
│   └── EvidenceReview/
│       ├── Models/
│       ├── Data/
│       ├── Stores/
│       └── Views/
└── Resources/
    ├── Assets.xcassets
    └── Localizable.xcstrings

SACDIAAdminTests/
├── Core/
├── Features/
├── Fixtures/
└── TestDoubles/

SACDIAAdminUITests/
├── Authentication/
├── CRUD/
└── Reviews/
```

## 5. Composition and dependency rules

```text
App ────────> Features ────────> Core
 │                 │               ▲
 └── composition ──┴───────────────┘
```

- `Core` no importa ningún feature.
- Un feature no importa otro feature.
- La coordinación entre features vive en `AppContainer` o `AppShellView`.
- Views no conocen URLs, status codes, Keychain ni JSON.
- Stores coordinan estado de pantalla y casos de uso; no construyen requests manualmente.
- Repositories traducen DTOs/API a modelos del feature.
- El backend sigue siendo autoridad sobre permisos, transiciones y reglas de negocio.

## 6. Navegación adaptable

### iPhone

Tres destinos primarios, visibles y estables:

1. **Resumen**
2. **Revisiones**
3. **Gestión**

Cada destino usa `NavigationStack`. Gestión muestra módulos autorizados agrupados y buscables; no se introduce un tab por entidad.

### iPad

`TabView(.sidebarAdaptable)` expone la jerarquía como sidebar. Los dominios de alta productividad usan `NavigationSplitView`:

```text
Sidebar del sistema | Lista filtrable | Detalle/inspector
```

### Presentation rules

- Formulario corto: sheet.
- Formulario largo o multisección: navegación dedicada en iPhone; form sheet amplia en iPad.
- Confirmación destructiva: `confirmationDialog` con nombre e impacto concreto.
- Revisión con evidencia: detalle completo; nunca un popover estrecho.
- Acciones frecuentes: toolbar nativa.
- Acción principal contextual en revisión: barra inferior segura y visible.
- Swipe es acelerador opcional; siempre existe botón equivalente.
- Deep links se modelan desde el inicio con rutas tipadas, aunque se activen después.

## 7. Primitive state model

```swift
enum LoadState<Value: Sendable>: Sendable {
    case idle
    case loading(previous: Value?)
    case loaded(Value, freshness: DataFreshness)
    case empty
    case failed(APIError, previous: Value?)
}

enum MutationState: Sendable, Equatable {
    case idle
    case validating
    case submitting
    case succeeded
    case failed(APIError)
}

enum DataFreshness: Sendable, Equatable {
    case fresh
    case cached(savedAt: Date)
}
```

Rules:

- Mantener datos previos durante refresh evita parpadeos.
- Caché siempre muestra fecha de actualización.
- Mutaciones no se encolan offline.
- Un error de refresh no borra contenido cacheado.
- Cancelación de tarea no se presenta como error.

## 8. CRUD feature contract

Cada recurso implementa explícitamente:

```swift
protocol CountriesRepository: Sendable {
    func list(query: ListQuery) async throws -> Page<Country>
    func create(_ input: CountryDraft) async throws -> Country
    func update(id: Country.ID, input: CountryDraft) async throws -> Country
    func delete(id: Country.ID) async throws
}
```

El patrón compartido cubre:

- `ListQuery`: búsqueda, filtros, orden y cursor/página.
- `Page<Entity>`: items y metadata.
- `LoadState` y `MutationState`.
- decodificación de errores y violaciones por campo.
- caché read-only por endpoint/query.
- invalidación tras mutación exitosa.

Cada feature conserva:

- DTOs y `CodingKeys`.
- reglas locales del formulario.
- permisos de lectura/creación/edición/eliminación.
- copy y semántica de acciones.
- representación de la fila y detalle.
- política de caché.

### First reference CRUD

Usar **Countries** como slice inicial porque ya existe un contrato pequeño pero completo:

- list
- create
- update
- soft delete
- `name`
- `abbreviation`
- `active`
- permisos diferenciados

No llamar “Eliminar” a una operación que el backend documenta como desactivación.

## 9. Validation model

Tres capas:

1. **Input constraints:** formato, requerido, longitud y normalización.
2. **Cross-field rules:** reglas que dependen de varios campos.
3. **Server violations:** reglas autoritativas, duplicados, permisos y conflictos.

```swift
struct FormIssue: Identifiable, Equatable, Sendable {
    let id: String
    let field: String?
    let message: String
}
```

UX:

- No mostrar errores rojos antes de que el usuario interactúe.
- Validar al perder foco y al enviar.
- Mantener el error junto al campo.
- Al fallar submit, enfocar o desplazar al primer error.
- Preservar el formulario ante errores de red o `422`.
- Confirmar salida si existen cambios sin guardar.
- Deshabilitar controles únicamente mientras la mutación está activa.
- `403` siempre se maneja aunque el botón estuviera oculto por permisos.

## 10. Review workflow contract

Las revisiones usan un slice específico, no el contrato CRUD.

```text
Queue -> Detail -> Decision -> Confirmation -> Server result -> History
```

Rules:

- Aprobar y rechazar son transiciones server-authoritative.
- Rechazo exige motivo cuando el contrato lo requiera.
- Aprobación puede aceptar comentario opcional.
- No optimistic update.
- No auto-retry de decisiones.
- No swipe-to-approve/reject.
- Historial visible con actor, fecha, estado y comentario.
- Evidencia se presenta antes de las acciones.
- Bulk review se difiere hasta que un endpoint idempotente y criterios homogéneos estén documentados.

### First reference workflow

Usar **Evidence Review** o **Validation Review** como slice inicial, según cuál tenga contrato runtime estable al comenzar la implementación.

## 11. Authorization

- `Permission` envuelve strings documentados, sin inventar permisos frontend.
- La navegación se deriva de `authorization.effective.permissions`.
- `authorization.grants` se conserva para contexto y alcance territorial.
- Roles sirven para display/contexto, no para autorizar acciones.
- Un botón oculto no reemplaza validación backend.
- Si permisos cambian con la app abierta, un `403` actualiza sesión/autorización y muestra recuperación clara.
- Módulos sin permiso no aparecen; detalles abiertos que pierden permiso regresan de forma segura.

## 12. Authentication boundary

Scope visible:

- iniciar sesión;
- completar MFA cuando el contrato devuelva `mfa_pending`;
- solicitar recuperación por correo;
- cerrar sesión y manejar expiración como lifecycle obligatorio.

Security:

- access token en memoria;
- refresh/session credential únicamente en Keychain;
- una sola rotación concurrente mediante `SessionCoordinator` actor;
- una request se reintenta como máximo una vez después de refresh;
- nunca registrar tokens, contraseñas, PII o bodies sensibles;
- validar elegibilidad administrativa con la misma política de roles del panel web y volver a validarla contra `GET /auth/me`;
- obtener permisos y alcances exclusivamente de `authorization.effective` y `authorization.grants`.

Password recovery phase 1:

- enviar email a `POST /auth/password/reset-request`;
- mostrar respuesta no enumerativa;
- explicar que el cambio se completa desde el enlace recibido;
- soportar deep link futuro, pero no inventar el endpoint de confirmación.

## 13. Read-only offline cache

```swift
enum CachePolicy: Sendable {
    case noStore
    case memory
    case protectedDisk(ttl: Duration)
}
```

- Cachear respuestas tipadas, no modelos editables.
- Archivos con protección de datos iOS.
- Key derivada de endpoint + query normalizada + scope del usuario.
- Borrar caché en logout, cambio de cuenta o revocación.
- `noStore` por defecto para salud, información legal, credenciales y evidencia sensible.
- No mezclar caché de dos usuarios ni dos alcances territoriales.
- Mostrar `OfflineBanner` y timestamp.
- Botones de mutación deshabilitados offline con explicación visible.

## 14. Design engineering rules

### Visual system

- SF Pro mediante estilos semánticos de SwiftUI; no tamaños fijos.
- SF Symbols antes que iconos custom.
- Colores semánticos con light/dark/high-contrast.
- Material solo en chrome flotante; no apilar superficies translúcidas.
- Contenido primero; cards solo cuando expresen agrupación real.
- Touch targets mínimos de 44×44 pt y separación suficiente.
- Dynamic Type, VoiceOver, Switch Control y teclado de iPad desde el primer slice.

### Motion

- Navegación frecuente: sin animación decorativa.
- Press feedback: inmediato mediante controles nativos.
- Sheets/popovers: transiciones del sistema, ancladas a su origen.
- Gestos: 1:1, interrumpibles y con botón alternativo.
- Éxito/error/commit: haptic puntual y sincronizado con el cambio visual.
- Reducir movimiento: crossfade o transición estática.
- Reducir transparencia: superficies sólidas.
- Nada entra desde `scale(0)`.
- No bloquear interacción mientras termina una transición.

### Feedback

- Loading inicial: skeleton/placeholder estructural cuando ayude.
- Refresh: conservar contenido y mostrar progreso discreto.
- Empty: explicar qué falta y ofrecer una acción autorizada.
- Error: mensaje específico + retry cuando sea seguro.
- Success: cambio de estado visible; toast/banner solo si agrega información.
- Destructive: confirmación únicamente si la acción es riesgosa o irreversible.

## 15. Testing strategy

### Unit — Swift Testing

- decodificación de envelopes, errores y paginación;
- validadores y normalización;
- permisos y módulos visibles;
- `LoadState`/`MutationState`;
- refresh concurrente único;
- TTL, aislamiento por usuario y políticas `noStore`;
- stores CRUD;
- transiciones de review;
- cancelación y retry seguro.

### Integration

- `URLProtocol` stub para requests/responses.
- fixtures versionadas con payloads canónicos.
- `401 -> refresh -> retry once`.
- `403`, `409`, `422`, `429`, `500` y offline.
- logout borra sesión y caché.

### UI — XCTest

- login y recuperación;
- layout iPhone compacto;
- layout iPad split view;
- crear/editar/desactivar país;
- errores inline;
- revisión aprobar/rechazar;
- Dynamic Type grande;
- VoiceOver labels;
- Reduced Motion;
- offline read-only.

> Los comandos de build/test se ejecutarán únicamente cuando el usuario lo autorice expresamente, conforme a `AGENTS.md`.

## 16. Implementation tasks

### Task 1: Record the architecture boundaries

**Files:**

- Create: `docs/architecture/adr-001-vertical-slices.md`
- Create: `docs/architecture/adr-002-adaptive-navigation.md`
- Create: `docs/architecture/adr-003-read-only-offline-cache.md`
- Modify: `docs/architecture.md`

**Steps:**

1. Escribir ADRs con contexto, decisión, tradeoffs y revisit trigger.
2. Documentar explícitamente que reviews no usan el contrato CRUD.
3. Documentar el bloqueo de autenticación administrativa nativa.
4. Ejecutar `git diff --check`.
5. Commit: `docs: define iOS admin architecture boundaries`.

### Task 2: Build networking and error contracts with TDD

**Files:**

- Create: `SACDIAAdmin/Core/Networking/APIEndpoint.swift`
- Create: `SACDIAAdmin/Core/Networking/APIClient.swift`
- Create: `SACDIAAdmin/Core/Networking/APIEnvelope.swift`
- Create: `SACDIAAdmin/Core/Networking/APIError.swift`
- Create: `SACDIAAdmin/Core/Networking/FieldViolation.swift`
- Create: `SACDIAAdmin/Core/Networking/Page.swift`
- Test: `SACDIAAdminTests/Core/Networking/APIClientTests.swift`
- Test: `SACDIAAdminTests/Core/Networking/APIErrorTests.swift`
- Create: `SACDIAAdminTests/TestDoubles/URLProtocolStub.swift`

**Steps:**

1. Escribir fixtures de success, pagination y validation error.
2. Escribir pruebas fallidas de decoding y error mapping.
3. Implementar tipos mínimos y `APIClient` actor.
4. Probar cancelación y retry policy.
5. Validar sintaxis sin build en la sesión de implementación.
6. Con autorización explícita, ejecutar tests focalizados.
7. Commit: `feat: add typed API client foundation`.

### Task 3: Build session and minimal authentication boundary

**Files:**

- Create: `SACDIAAdmin/Core/Persistence/KeychainSessionStore.swift`
- Create: `SACDIAAdmin/Core/Networking/SessionCoordinator.swift`
- Create: `SACDIAAdmin/Features/Authentication/Models/AuthModels.swift`
- Create: `SACDIAAdmin/Features/Authentication/Data/AuthRepository.swift`
- Create: `SACDIAAdmin/Features/Authentication/Stores/LoginStore.swift`
- Create: `SACDIAAdmin/Features/Authentication/Stores/PasswordRecoveryStore.swift`
- Create: `SACDIAAdmin/Features/Authentication/Views/LoginView.swift`
- Create: `SACDIAAdmin/Features/Authentication/Views/MFAChallengeView.swift`
- Create: `SACDIAAdmin/Features/Authentication/Views/PasswordRecoveryView.swift`
- Test: `SACDIAAdminTests/Features/Authentication/*`

**Steps:**

1. Escribir pruebas de Keychain, refresh serialization y non-enumerative recovery.
2. Implementar protocolos y stores sin acoplarlos a una URL admin inventada.
3. Implementar UI nativa accesible.
4. Conectar password reset request publicado.
5. Conectar login productivo solo después de publicar el contrato admin iOS.
6. Commit: `feat: add minimal admin authentication boundary`.

### Task 4: Build adaptive app shell

**Files:**

- Create: `SACDIAAdmin/App/AppContainer.swift`
- Create: `SACDIAAdmin/App/AppSession.swift`
- Create: `SACDIAAdmin/App/AppRoute.swift`
- Create: `SACDIAAdmin/App/AppShellView.swift`
- Create: `SACDIAAdmin/Features/Dashboard/Views/DashboardView.swift`
- Create: `SACDIAAdmin/Features/Management/Views/ManagementHomeView.swift`
- Modify: `SACDIAAdmin/App/SACDIAAdminApp.swift`
- Modify: `SACDIAAdmin/App/AppRootView.swift`
- Test: `SACDIAAdminTests/App/AppRouteTests.swift`

**Steps:**

1. Escribir pruebas de rutas autorizadas.
2. Implementar tabs compactos y sidebar adaptable.
3. Implementar empty detail para iPad.
4. Verificar preservación de selección al rotar/cambiar tamaño.
5. Commit: `feat: add adaptive admin navigation shell`.

### Task 5: Build operational UI primitives

**Files:**

- Create: `SACDIAAdmin/Core/Operations/*`
- Create: `SACDIAAdmin/Core/DesignSystem/DesignTokens.swift`
- Create: `SACDIAAdmin/Core/DesignSystem/MotionTokens.swift`
- Create: `SACDIAAdmin/Core/DesignSystem/Components/*`
- Test: `SACDIAAdminTests/Core/Operations/*`

**Steps:**

1. Escribir pruebas de estados y field issue mapping.
2. Implementar componentes con native controls.
3. Añadir previews para loaded/loading/empty/error/offline.
4. Auditar 44 pt, Dynamic Type y VoiceOver.
5. Commit: `feat: add admin operation UI primitives`.

### Task 6: Implement Countries as the reference CRUD

**Files:**

- Create: `SACDIAAdmin/Features/Countries/Models/Country.swift`
- Create: `SACDIAAdmin/Features/Countries/Models/CountryDraft.swift`
- Create: `SACDIAAdmin/Features/Countries/Data/CountriesEndpoint.swift`
- Create: `SACDIAAdmin/Features/Countries/Data/CountriesRepository.swift`
- Create: `SACDIAAdmin/Features/Countries/Validation/CountryValidator.swift`
- Create: `SACDIAAdmin/Features/Countries/Stores/CountriesListStore.swift`
- Create: `SACDIAAdmin/Features/Countries/Stores/CountryFormStore.swift`
- Create: `SACDIAAdmin/Features/Countries/Views/CountriesListView.swift`
- Create: `SACDIAAdmin/Features/Countries/Views/CountryDetailView.swift`
- Create: `SACDIAAdmin/Features/Countries/Views/CountryFormView.swift`
- Test: `SACDIAAdminTests/Features/Countries/*`

**Steps:**

1. Escribir tests del validator y repository.
2. Escribir tests de list/filter/pagination.
3. Escribir tests de create/update/deactivate y permisos.
4. Implementar DTOs con `CodingKeys` explícitos.
5. Implementar iPhone list-detail y iPad split layout.
6. Implementar dirty-state dismissal y field errors.
7. Invalidar caché solo después de success.
8. Commit: `feat: add countries reference CRUD`.

### Task 7: Implement the reference review workflow

**Files:**

- Create: `SACDIAAdmin/Features/EvidenceReview/Models/*`
- Create: `SACDIAAdmin/Features/EvidenceReview/Data/*`
- Create: `SACDIAAdmin/Features/EvidenceReview/Stores/ReviewQueueStore.swift`
- Create: `SACDIAAdmin/Features/EvidenceReview/Stores/ReviewDetailStore.swift`
- Create: `SACDIAAdmin/Features/EvidenceReview/Views/ReviewQueueView.swift`
- Create: `SACDIAAdmin/Features/EvidenceReview/Views/ReviewDetailView.swift`
- Create: `SACDIAAdmin/Features/EvidenceReview/Views/ReviewDecisionView.swift`
- Create: `SACDIAAdmin/Features/EvidenceReview/Views/ReviewHistoryView.swift`
- Test: `SACDIAAdminTests/Features/EvidenceReview/*`

**Steps:**

1. Confirmar endpoint, status y permisos en docs runtime.
2. Escribir tests de estados y decisiones.
3. Implementar queue/list-detail.
4. Implementar evidencia antes de action bar.
5. Implementar rejection reason y confirmation.
6. Implementar historial.
7. Verificar que no exista optimistic update ni auto-retry.
8. Commit: `feat: add reference evidence review workflow`.

### Task 8: Add protected read cache

**Files:**

- Create: `SACDIAAdmin/Core/Persistence/CachePolicy.swift`
- Create: `SACDIAAdmin/Core/Persistence/ReadCache.swift`
- Create: `SACDIAAdmin/Core/DesignSystem/Components/OfflineBanner.swift`
- Test: `SACDIAAdminTests/Core/Persistence/ReadCacheTests.swift`

**Steps:**

1. Escribir tests de TTL, file protection, user scope y logout purge.
2. Implementar actor cache.
3. Integrar stale-while-revalidate en Countries y Review Queue solo si la política lo permite.
4. Deshabilitar mutations offline con explicación.
5. Commit: `feat: add protected read-only offline cache`.

### Task 9: Add UI test target and accessibility coverage

**Files:**

- Modify: `SACDIAAdmin.xcodeproj/project.pbxproj`
- Create: `SACDIAAdminUITests/Authentication/*`
- Create: `SACDIAAdminUITests/CRUD/*`
- Create: `SACDIAAdminUITests/Reviews/*`
- Modify: `README.md`

**Steps:**

1. Añadir target UI test.
2. Añadir launch arguments para fixtures deterministas.
3. Cubrir iPhone/iPad, Dynamic Type y Reduced Motion.
4. Documentar comandos de validación.
5. Ejecutar tests únicamente con autorización expresa.
6. Commit: `test: add iOS admin accessibility UI coverage`.

### Task 10: Expand institutional geography with Unions

**Files:**

- Create: `SACDIAAdmin/Features/Unions/Models/*`
- Create: `SACDIAAdmin/Features/Unions/Data/*`
- Create: `SACDIAAdmin/Features/Unions/Validation/UnionValidator.swift`
- Create: `SACDIAAdmin/Features/Unions/Stores/*`
- Create: `SACDIAAdmin/Features/Unions/Views/*`
- Modify: `SACDIAAdmin/Features/Management/Views/ManagementHomeView.swift`
- Modify: `SACDIAAdmin/Core/Authorization/AuthorizationContext.swift`
- Modify: `SACDIAAdmin/App/AppContainer.swift`
- Test: `SACDIAAdminTests/Features/Unions/*`

**Contract:**

- `GET /admin/unions?countryId=&divisionId=`
- `POST /admin/unions`
- `PATCH /admin/unions/:unionId`
- `DELETE /admin/unions/:unionId` como desactivación
- `GET /admin/countries` y `GET /admin/divisions` como catálogos auxiliares
- permisos `unions:read|create|update|delete`; los catálogos auxiliares requieren `countries:read`
- `ADMIN_UNION_HAS_ACTIVE_LOCAL_FIELDS` bloquea la desactivación

**Steps:**

1. Implementar DTOs con `CodingKeys` explícitos y filtros publicados.
2. Mantener Unions sin persistencia offline; solo Countries conserva caché protegida.
3. Implementar búsqueda, filtros, list-detail adaptable y formularios con dirty state.
4. Fallar cerrado cuando falte `countries:read` para resolver padres institucionales.
5. Añadir tests de contrato, validación, permisos y stores.
6. Validar estáticamente sin ejecutar build.

### Task 11: Expand institutional geography with Local Fields

**Files:**

- Create: `SACDIAAdmin/Features/LocalFields/Models/*`
- Create: `SACDIAAdmin/Features/LocalFields/Data/*`
- Create: `SACDIAAdmin/Features/LocalFields/Validation/LocalFieldValidator.swift`
- Create: `SACDIAAdmin/Features/LocalFields/Stores/*`
- Create: `SACDIAAdmin/Features/LocalFields/Views/*`
- Modify: `SACDIAAdmin/Features/Management/Views/ManagementHomeView.swift`
- Modify: `SACDIAAdmin/Core/Authorization/AuthorizationContext.swift`
- Modify: `SACDIAAdmin/App/AppContainer.swift`
- Test: `SACDIAAdminTests/Features/LocalFields/*`

**Contract:**

- `GET /admin/local-fields?unionId=`
- `POST /admin/local-fields`
- `PATCH /admin/local-fields/:localFieldId`
- `DELETE /admin/local-fields/:localFieldId` como desactivación
- `GET /admin/unions` como catálogo auxiliar
- permisos `local_fields:read|create|update|delete`; el catálogo auxiliar requiere `unions:read`
- `ADMIN_LOCAL_FIELD_HAS_ACTIVE_DISTRICTS` bloquea la desactivación

**Steps:**

1. Implementar DTOs con `CodingKeys` explícitos y el filtro `unionId`.
2. Mantener Local Fields sin persistencia offline; solo Countries conserva caché protegida.
3. Implementar búsqueda, filtro, list-detail adaptable y formularios con dirty state.
4. Fallar cerrado cuando falte `unions:read` para resolver la unión padre.
5. Añadir tests de contrato, validación, permisos y stores.
6. Validar estáticamente sin ejecutar build.

### Task 12: Expand institutional geography with Districts

**Files:**

- Create: `SACDIAAdmin/Features/Districts/Models/*`
- Create: `SACDIAAdmin/Features/Districts/Data/*`
- Create: `SACDIAAdmin/Features/Districts/Validation/DistrictValidator.swift`
- Create: `SACDIAAdmin/Features/Districts/Stores/*`
- Create: `SACDIAAdmin/Features/Districts/Views/*`
- Modify: `SACDIAAdmin/Features/Management/Views/ManagementHomeView.swift`
- Modify: `SACDIAAdmin/Core/Authorization/AuthorizationContext.swift`
- Modify: `SACDIAAdmin/App/AppContainer.swift`
- Test: `SACDIAAdminTests/Features/Districts/*`

**Contract:**

- `GET /admin/districts?localFieldId=`
- `POST /admin/districts`
- `PATCH /admin/districts/:districtId`
- `DELETE /admin/districts/:districtId` como desactivación
- `GET /admin/local-fields` como catálogo auxiliar
- permisos `districts:read|create|update|delete`; el catálogo auxiliar requiere `local_fields:read`
- `ADMIN_DISTRICT_HAS_ACTIVE_CHURCHES` bloquea la desactivación

**Steps:**

1. Alinear backend, panel y documentación para usar los permisos canónicos `districts:*`.
2. Implementar DTOs con `districlub_type_id` explícito y el filtro `localFieldId`.
3. Mantener Districts sin persistencia offline; solo Countries conserva caché protegida.
4. Implementar búsqueda, filtro, list-detail adaptable y formularios con dirty state.
5. Fallar cerrado cuando falte `local_fields:read` para resolver el campo local padre.
6. Añadir tests de contrato, validación, permisos y stores.
7. Validar estáticamente sin ejecutar build.

### Task 13: Expand institutional geography with Churches

**Files:**

- Create: `SACDIAAdmin/Features/Churches/Models/*`
- Create: `SACDIAAdmin/Features/Churches/Data/*`
- Create: `SACDIAAdmin/Features/Churches/Validation/ChurchValidator.swift`
- Create: `SACDIAAdmin/Features/Churches/Stores/*`
- Create: `SACDIAAdmin/Features/Churches/Views/*`
- Modify: `SACDIAAdmin/Features/Management/Views/ManagementHomeView.swift`
- Modify: `SACDIAAdmin/Core/Authorization/AuthorizationContext.swift`
- Modify: `SACDIAAdmin/App/AppContainer.swift`
- Test: `SACDIAAdminTests/Features/Churches/*`

**Contract:**

- `GET /admin/churches?districtId=`
- `POST /admin/churches`
- `PATCH /admin/churches/:churchId`
- `DELETE /admin/churches/:churchId` como desactivación
- `GET /admin/districts` como catálogo auxiliar
- permisos `churches:read|create|update|delete`; el catálogo auxiliar requiere `districts:read`
- `ADMIN_CHURCH_NAME_CONFLICT` identifica nombres duplicados dentro del distrito

**Steps:**

1. Alinear el panel con los permisos canónicos `churches:*`.
2. Implementar DTOs con `church_id` y `districlub_type_id` explícitos y el filtro `districtId`.
3. Mantener Churches sin persistencia offline; solo Countries conserva caché protegida.
4. Implementar búsqueda, filtro, list-detail adaptable y formularios con dirty state.
5. Fallar cerrado cuando falte `districts:read` para resolver el distrito padre.
6. Mantener DELETE como desactivación lógica sin inventar conflictos de dependencias.
7. Añadir tests de contrato, validación, permisos y stores.
8. Validar estáticamente sin ejecutar build.

### Task 14: Add Club Types reference catalog

**Files:**

- Create: `SACDIAAdmin/Features/ClubTypes/Models/*`
- Create: `SACDIAAdmin/Features/ClubTypes/Data/*`
- Create: `SACDIAAdmin/Features/ClubTypes/Validation/ClubTypeValidator.swift`
- Create: `SACDIAAdmin/Features/ClubTypes/Stores/*`
- Create: `SACDIAAdmin/Features/ClubTypes/Views/*`
- Modify: `SACDIAAdmin/Features/Management/Views/ManagementHomeView.swift`
- Modify: `SACDIAAdmin/Core/Authorization/AuthorizationContext.swift`
- Modify: `SACDIAAdmin/App/AppRoute.swift`
- Modify: `SACDIAAdmin/App/AppContainer.swift`
- Test: `SACDIAAdminTests/Features/ClubTypes/*`

**Contract:**

- `GET /admin/club-types`
- `POST /admin/club-types` with `catalogs:create` and global role `super-admin`
- `PATCH /admin/club-types/:clubTypeId` with `catalogs:update`
- `DELETE /admin/club-types/:clubTypeId` as soft deactivation, with `catalogs:delete` and global role `super-admin`
- Response identity is `club_type_id`; payload fields are `name` and `active`
- `ADMIN_CLUB_TYPE_NAME_CONFLICT` rejects duplicates; `ADMIN_CLUB_TYPE_IN_USE` blocks deactivation when active sections exist

**Steps:**

1. Implement typed DTOs, endpoint builders and repository methods without inventing translations or local persistence.
2. Gate navigation by `catalogs:read`, keep mutations online, and enforce the backend super-admin restriction before submission.
3. Add list/search, detail, destructive confirmation, dirty-state dismissal and field validation.
4. Add contract, repository, store and validation tests.
5. Validate statically without executing a build.

### Task 15: Integrate administrative reference catalogs

The management surface now provides a dedicated adaptive catalog workspace for Club Ideals, Relationship Types, Allergies, Diseases, Medicines, Activity Types, Finance Categories, Inventory Categories, Camporee Event Types, and Honor Categories. The workspace injects each repository through `AppContainer`, synchronizes authorization and connectivity, and exposes only modules allowed by the backend permission plus the global `admin` or `super-admin` role. Club Ideals consume the already-loaded Club Types lookup within the workspace to avoid a duplicate parent-catalog request.

**Non-blocking warnings:**

- The dedicated workspace currently renders inside the existing Management `NavigationSplitView`; validate column behavior on iPad before a navigation architecture refactor.
- Several catalog contracts accept translations for writes without returning existing translations; edits preserve the primary fields but cannot prefill server-side translation values.

## 17. Definition of done

- No contrato API inventado.
- Login admin productivo usa el contrato común publicado y valida autorización canónica en `/auth/me`.
- iPhone y iPad tienen navegación nativa y coherente.
- Primer CRUD y primer review workflow validan la arquitectura.
- Mutaciones fallan cerrado cuando no hay conexión.
- Caché está aislada por usuario/scope y nunca mezcla datos sensibles.
- `403` y `422` tienen recuperación clara.
- Dynamic Type, VoiceOver, Reduced Motion y alto contraste están cubiertos.
- Motion es funcional, breve e interrumpible.
- No se añadió una dependencia externa sin ADR.
- Documentación canónica se actualiza cuando cambie un contrato.
