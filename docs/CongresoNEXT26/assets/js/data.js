/* ===========================================================
   DATOS DE LA LÍNEA DEL TIEMPO · 2.º Congreso Internacional NEXT UTXJ 2026
   Para editar cualquier texto basta con cambiarlo aquí; la página se arma sola.
   Campos: dia, fecha, hora, tipo (magistral | taller), titulo, ponente, lugar,
           foto, asistio (true/false), conclusion, puntos[], reto
   =========================================================== */

window.ESTUDIANTE = {
  nombre: "Erick Uriel Perez Valenzuela",
  matricula: "240485",
  carrera: "Ingeniería en Tecnologías de la Información e Innovación Digital",
  universidad: "Universidad Tecnológica de Xicotepec de Juárez",
  evento: "2.º Congreso Internacional NEXT UTXJ 2026",
  fechas: "23 al 27 de noviembre de 2026",
  retoGeneral:
    "Convertir lo aprendido en el congreso en hábitos y proyectos reales: usar la IA como apoyo y no como atajo, cuidar la seguridad y la ética de lo que construyo, y seguir aprendiendo con constancia."
};

window.DIAS = [
  { id: "lun", nombre: "Lunes",     fecha: "23 de noviembre", modalidad: "Conferencias virtuales (Zoom)" },
  { id: "mar", nombre: "Martes",    fecha: "24 de noviembre", modalidad: "No asistí" },
  { id: "mie", nombre: "Miércoles", fecha: "25 de noviembre", modalidad: "Centro Cultural Xicotepec" },
  { id: "jue", nombre: "Jueves",    fecha: "26 de noviembre", modalidad: "Cancha techada y Laboratorio TI" },
  { id: "vie", nombre: "Viernes",   fecha: "27 de noviembre", modalidad: "Cancha techada de la UTXJ" }
];

window.ACTIVIDADES = [
  /* ============================ LUNES ============================ */
  {
    dia: "lun", hora: "09:00", tipo: "magistral", asistio: true, foto: "mon1.jpg",
    titulo: "De las Palabras a la Inteligencia Artificial: PLN en Español",
    ponente: "Dr. Victor Giovanni Morales Trujillo", lugar: "Conferencia virtual",
    conclusion: "Entendí que el Procesamiento de Lenguaje Natural es la base de los asistentes y chatbots que uso todos los días, y que el español todavía tiene menos recursos que el inglés. Cada día se genera una enorme cantidad de texto (reseñas, mensajes, noticias) y la tarea es convertirlo en información útil.",
    puntos: ["Más de 6 mil millones de personas usan internet y gran parte de lo que publican es texto sin estructura.", "Analizar opiniones y comentarios permite tomar decisiones con datos.", "Los modelos de lenguaje en español necesitan más datos y mejor calidad."],
    reto: "Hacer un pequeño análisis de sentimientos en español con comentarios reales y documentarlo en mi GitHub."
  },
  {
    dia: "lun", hora: "10:00", tipo: "magistral", asistio: true, foto: "mon2.jpg",
    titulo: "Innovación digital con IA responsable e inclusiva: sesgos algorítmicos, transparencia y representación equitativa",
    ponente: "Dra. Yenny Villuendas-Rey", lugar: "Conferencia virtual",
    conclusion: "La IA ya participa en decisiones de alto impacto como salud, educación, empleo y servicios públicos. Si los datos tienen sesgos, el sistema los repite y los amplía, por eso entre más impacto tiene una decisión, más rigor y supervisión debe haber.",
    puntos: ["Los sesgos nacen de los datos y de quién los diseña.", "Transparencia y explicabilidad son parte del diseño, no un extra.", "La automatización puede ampliar capacidades… y también consecuencias."],
    reto: "Revisar los datos de mis próximos proyectos buscando posibles sesgos antes de entrenar o usar cualquier modelo."
  },
  {
    dia: "lun", hora: "11:00", tipo: "magistral", asistio: true, foto: "mon3.jpg",
    titulo: "No se acabó el futuro: cómo trabajar con IA, LLMs y agentes sin quedarte atrás",
    ponente: "Mtra. Erika Vilches González", lugar: "Conferencia virtual",
    conclusion: "La IA no viene a quitar el lugar de quien sabe usarla, sino de quien la ignora. Trabajar con LLMs y agentes exige saber pedir bien, verificar lo que responden y mantenerse actualizado.",
    puntos: ["Los agentes pueden encadenar tareas, pero siempre necesitan supervisión humana.", "Saber formular instrucciones claras es una habilidad profesional.", "Aprender de forma continua es la mejor defensa para no quedarse atrás."],
    reto: "Dedicar tiempo cada semana a probar una herramienta nueva de IA y escribir qué aprendí."
  },
  {
    dia: "lun", hora: "13:00", tipo: "magistral", asistio: true, foto: "mon4.jpg",
    titulo: "Hackeando Mentes: La ingeniería social y su impacto en México",
    ponente: "MGTI Ricardo Luis Ignacio Sánchez", lugar: "Conferencia virtual",
    conclusion: "Muchos ataques no vulneran sistemas sino personas: se aprovechan de la confianza, la prisa o el miedo. La mejor defensa es la conciencia y el hábito de desconfiar y verificar.",
    puntos: ["Phishing, vishing y suplantación son las técnicas más frecuentes.", "Un solo clic o un dato compartido puede abrir la puerta a un ataque.", "Las contraseñas robustas y la verificación en dos pasos reducen el riesgo."],
    reto: "Activar la verificación en dos pasos en todas mis cuentas y enseñar a mi familia a detectar mensajes sospechosos."
  },
  {
    dia: "lun", hora: "14:00", tipo: "magistral", asistio: true, foto: "mon5.jpg",
    titulo: "Ask Me Anything: Pregunta lo que quieras a un Ex-Googler y emprendedor en IA Responsable",
    ponente: "Dr. Héctor Manuel Pérez Urbina", lugar: "Conferencia virtual",
    conclusion: "Fue una conversación abierta sobre cómo se construye una carrera en tecnología y qué significa emprender con IA de forma responsable. Lo que más me quedó es que la curiosidad y la disciplina valen tanto como el título.",
    puntos: ["Trabajar en una gran empresa tecnológica exige preparación constante.", "Emprender con IA implica pensar en el impacto social desde el inicio.", "Preguntar sin miedo también es una forma de aprender."],
    reto: "Armar un plan de carrera a 3 años con metas técnicas y proyectos concretos."
  },
  {
    dia: "lun", hora: "15:00", tipo: "magistral", asistio: true, foto: "mon6.jpg",
    titulo: "IA en entornos de desarrollo reales",
    ponente: "I.S.C. Irving Jahir Ramírez Flores", lugar: "Conferencia virtual",
    conclusion: "Todos los grandes empezaron jóvenes y sin fama; lo que cuenta es la constancia y las herramientas que se usan. La IA acelera el trabajo del programador, pero el criterio para revisar y decidir sigue siendo mío.",
    puntos: ["Los asistentes de código ahorran tiempo en tareas repetitivas.", "Hay que revisar, probar y entender el código que genera la IA.", "Las prácticas profesionales (Git, pruebas, revisión) siguen siendo esenciales."],
    reto: "Usar un asistente de IA en un proyecto real de la escuela documentando qué acepto, qué corrijo y por qué."
  },
  {
    dia: "lun", hora: "16:00", tipo: "magistral", asistio: true, foto: "mon7.jpg",
    titulo: "Multimodal Architecture for Mobile Robot Navigation Combining Natural Language Commands and Learning from Demonstration",
    ponente: "Mtro. Alexander Agudelo Cardenas", lugar: "Conferencia virtual",
    conclusion: "Vi cómo un robot móvil puede entender instrucciones en lenguaje natural y además aprender observando demostraciones humanas. Combinar varias fuentes de información (texto, visión, movimiento) hace que la navegación sea más flexible.",
    puntos: ["Arquitectura multimodal: lenguaje + percepción + control.", "Aprender por demostración reduce la programación manual.", "La robótica y la IA se vuelven cada vez más inseparables."],
    reto: "Investigar y probar un simulador de robots sencillo para entender cómo se conectan sensores y decisiones."
  },
  {
    dia: "lun", hora: "17:00", tipo: "magistral", asistio: true, foto: "mon8.jpg",
    titulo: "Análisis de datos para la toma de decisiones estratégicas",
    ponente: "Dra. Lesly Katherin Herrera Riveros", lugar: "Conferencia virtual",
    conclusion: "Los datos por sí solos no sirven; lo valioso es convertirlos en información que apoye decisiones. Un buen análisis parte de una pregunta clara, datos confiables y una forma de comunicar el resultado.",
    puntos: ["De los datos a la decisión: limpiar, analizar y visualizar.", "Las decisiones estratégicas se apoyan en indicadores claros.", "Contar la historia de los datos es parte del trabajo del analista."],
    reto: "Practicar con un conjunto de datos abierto y presentar mis hallazgos en un tablero sencillo."
  },

  /* ============================ MARTES ============================ */
  {
    dia: "mar", hora: "Todo el día", tipo: "magistral", asistio: false, foto: "",
    titulo: "Ponencias y actividades del martes 24 de noviembre",
    ponente: "Según programa oficial del congreso", lugar: "—",
    conclusion: "", puntos: [], reto: ""
  },

  /* ========================== MIÉRCOLES ========================== */
  {
    dia: "mie", hora: "09:00", tipo: "magistral", asistio: true, foto: "mie1.jpg",
    titulo: "Análisis de la marcha humana basado en inteligencia artificial y ambientes virtuales",
    ponente: "Dr. Juan Carlos González Islas", lugar: "Centro Cultural Xicotepec",
    conclusion: "La forma en que una persona camina puede medirse y analizarse con sensores, IA y entornos virtuales. Esto abre la puerta a mejores diagnósticos y a procesos de rehabilitación más precisos.",
    puntos: ["La marcha humana genera datos útiles para la salud.", "Los ambientes virtuales sirven para simular y entrenar.", "La IA ayuda a detectar patrones que a simple vista pasan desapercibidos."],
    reto: "Explorar cómo se captura movimiento con la cámara o sensores del celular y qué datos se pueden obtener."
  },
  {
    dia: "mie", hora: "09:50", tipo: "magistral", asistio: true, foto: "mie2.jpg",
    titulo: "Estado Actual de la Inteligencia Artificial",
    ponente: "Dr. Félix Agustín Castro Espinoza", lugar: "Centro Cultural Xicotepec",
    conclusion: "Un panorama de dónde está hoy la IA: qué puede hacer bien, qué todavía no y hacia dónde va. Entendí que es una herramienta poderosa pero con límites, y que conocerlos evita esperar de ella algo que no puede dar.",
    puntos: ["La IA actual es muy buena en tareas específicas, no en todo.", "Los avances recientes se deben a más datos y más poder de cómputo.", "Comprender sus límites es tan importante como conocer sus capacidades."],
    reto: "Hacer un resumen propio de los tipos de IA (aprendizaje automático, profundo, generativa) con ejemplos."
  },
  {
    dia: "mie", hora: "10:40", tipo: "magistral", asistio: true, foto: "mie3.jpg",
    titulo: "Conectar, proteger y evolucionar: seguridad informática en la era de la inteligencia artificial",
    ponente: "Ing. Sergio Cruz Molina", lugar: "Centro Cultural Xicotepec",
    conclusion: "La IA también cambia la seguridad: ayuda a defender, pero los atacantes la usan para automatizar fraudes y ataques. Proteger un sistema es un proceso continuo, no algo que se hace una sola vez.",
    puntos: ["La IA mejora la detección de amenazas y anomalías.", "También facilita ataques más convincentes, como el phishing.", "Seguridad en capas: personas, procesos y tecnología."],
    reto: "Aplicar buenas prácticas de seguridad (contraseñas, actualizaciones, respaldos) a mi equipo y a mis proyectos."
  },
  {
    dia: "mie", hora: "12:00", tipo: "magistral", asistio: true, foto: "mie4.jpg",
    titulo: "Machine Learning: aplicaciones en la salud",
    ponente: "Dra. Abril Valeria Uriarte Arcia", lugar: "Centro Cultural Xicotepec",
    conclusion: "El aprendizaje automático ya se usa para apoyar el diagnóstico, predecir riesgos y analizar imágenes médicas. Lo importante es que apoya al especialista, no lo reemplaza, y que los datos deben tratarse con mucho cuidado.",
    puntos: ["Clasificación y predicción aplicadas a datos clínicos.", "La calidad de los datos define la calidad del modelo.", "La privacidad de los pacientes es una prioridad."],
    reto: "Entrenar un modelo sencillo con un conjunto de datos público de salud para entender el flujo completo."
  },
  {
    dia: "mie", hora: "12:50", tipo: "magistral", asistio: true, foto: "mie5.jpg",
    titulo: "La transición hacia el diagnóstico Médico Aumentado por IA",
    ponente: "Dr. Antonio Alarcón Paredes", lugar: "Centro Cultural Xicotepec",
    conclusion: "El concepto de medicina aumentada plantea que la IA acompaña al médico con información y alertas, mientras la decisión final sigue siendo humana. La transición exige confianza, validación y trabajo conjunto entre médicos e ingenieros.",
    puntos: ["IA como segunda opinión, no como sustituto.", "Validar los modelos en contextos clínicos reales es indispensable.", "Los ingenieros en TI tenemos un papel clave en estos sistemas."],
    reto: "Investigar un caso real de diagnóstico asistido por IA y analizar sus beneficios y riesgos."
  },
  {
    dia: "mie", hora: "13:40", tipo: "magistral", asistio: true, foto: "mie6.jpg",
    titulo: "Descifrando el sueño: El impacto de la Inteligencia Artificial en la Apnea Obstructiva",
    ponente: "Dr. Elías Jesús Ventura Molina", lugar: "Centro Cultural Xicotepec",
    conclusion: "Los trastornos del sueño, como la apnea obstructiva, afectan la salud y pueden detectarse mejor analizando señales con IA. Muestra cómo la tecnología puede mejorar la calidad de vida de las personas.",
    puntos: ["Las señales del sueño generan datos que la IA puede analizar.", "La detección temprana mejora el tratamiento.", "La tecnología al servicio de la salud cotidiana."],
    reto: "Cuidar mis propios hábitos de sueño y averiguar cómo se analizan señales biomédicas con código."
  },

  /* ============================ JUEVES ============================ */
  {
    dia: "jue", hora: "09:00", tipo: "magistral", asistio: true, foto: "jue1.jpg",
    titulo: "Construyendo tu ventaja desde cero",
    ponente: "Adolfo Lazzari", lugar: "Cancha techada de la UTXJ",
    conclusion: "Nadie parte con ventaja, se construye con decisiones diarias: aprender, practicar y rodearse de buenas personas. Mi ventaja competitiva será lo que haga constantemente, no lo que tenga al comenzar.",
    puntos: ["La ventaja se construye con hábitos y constancia.", "Las habilidades y la red de contactos se cultivan desde ahora.", "Empezar desde cero no es una limitación, es un punto de partida."],
    reto: "Definir tres hábitos semanales (estudiar, practicar y compartir lo que aprendo) y cumplirlos por un mes."
  },
  {
    dia: "jue", hora: "14:00", tipo: "taller", asistio: true, foto: "jue-taller.jpg",
    titulo: "Houston, tenemos un bug: pruebas automatizadas y observabilidad en una app real, caso de uso OrbitaKids",
    ponente: "Ing. René Jesús Nochebuena Guerrero", lugar: "Laboratorio de cómputo 1 - TI",
    conclusion: "Un software que funciona hoy no garantiza que funcione mañana: las pruebas automatizadas detectan errores antes de que lleguen al usuario y la observabilidad (logs, métricas, trazas) permite entender qué pasa cuando algo falla.",
    puntos: ["Las pruebas automatizadas dan confianza para cambiar el código.", "Observabilidad: registrar para poder diagnosticar.", "Trabajar con un caso real (OrbitaKids) hace visible el valor de ambas."],
    reto: "Agregar pruebas automatizadas a uno de mis proyectos y revisar cómo mostrar errores con logs claros."
  },

  /* ============================ VIERNES ============================ */
  {
    dia: "vie", hora: "09:00", tipo: "magistral", asistio: true, foto: "vie1.jpg",
    titulo: "EL FRENÓN",
    ponente: "Duilio Jared Carrillo González", lugar: "Cancha techada de la UTXJ",
    conclusion: "Una historia de superación personal: no necesitas tener toda la vida resuelta para empezar a construirla y pedir ayuda no es debilidad. Me dejó claro que los tropiezos también forman el carácter.",
    puntos: ["«No necesitas tener toda tu vida resuelta para empezar a construirla».", "Cuando todo se derrumba, aprender a pedir ayuda.", "La disciplina del deporte aplicada a la vida y al estudio."],
    reto: "Cuando algo se me complique, pedir apoyo a tiempo en lugar de resolverlo todo solo."
  },
  {
    dia: "vie", hora: "10:30", tipo: "magistral", asistio: true, foto: "vie2.jpg",
    titulo: "IA - ¿tú sabes?",
    ponente: "L.S.C.A. Raúl Eduardo González Argote", lugar: "Cancha techada de la UTXJ",
    conclusion: "Mucha gente usa IA sin saber cómo funciona. Entender lo básico (qué es, qué hace y qué no) me permite usarla mejor y evitar confiar ciegamente en sus respuestas.",
    puntos: ["Diferencia entre IA, aprendizaje automático y IA generativa.", "Las respuestas de la IA pueden fallar y deben verificarse.", "Usarla con criterio es parte de la cultura digital."],
    reto: "Explicar con mis propias palabras cómo funciona la IA generativa a un compañero que no es del área."
  },
  {
    dia: "vie", hora: "11:10", tipo: "magistral", asistio: true, foto: "vie3.jpg",
    titulo: "Copilotos en el Aula: Código, Algoritmos y el Futuro de la Educación con IA",
    ponente: "Ing. Fernando Alberto Aguilar Cano", lugar: "Cancha techada de la UTXJ",
    conclusion: "Los copilotos de IA pueden ser tutores que explican, sugieren y revisan, siempre que yo siga pensando. Aprender a programar con IA implica entender los algoritmos y no solo copiar el resultado.",
    puntos: ["La IA como apoyo para aprender código y algoritmos.", "El riesgo de depender de ella sin comprender.", "El futuro de la educación será híbrido entre docentes, estudiantes e IA."],
    reto: "Resolver ejercicios primero por mi cuenta y usar el copiloto solo para comparar y mejorar."
  },
  {
    dia: "vie", hora: "12:45", tipo: "magistral", asistio: true, foto: "vie4.jpg",
    titulo: "¿De qué escuela vienes?",
    ponente: "I.T.I.C. Rodolfo J. Cuevas Cabrera", lugar: "Cancha techada de la UTXJ",
    conclusion: "El lugar de origen no define hasta dónde puedes llegar: lo que cuenta es el esfuerzo y las habilidades que demuestras. Estudiar en una universidad tecnológica puede abrir puertas si se aprovecha cada oportunidad.",
    puntos: ["Lo que sabes hacer pesa más que el nombre de la escuela.", "Las prácticas y los proyectos son tu carta de presentación.", "Orgullo por la formación práctica de la UTXJ."],
    reto: "Construir un portafolio de proyectos en GitHub que hable por mí."
  },
  {
    dia: "vie", hora: "13:30", tipo: "magistral", asistio: true, foto: "vie5.jpg",
    titulo: "Del Código al Dato: Construyendo la Tecnología del Futuro",
    ponente: "Ing. Uriel Arturo Leal Romero", lugar: "Cancha techada de la UTXJ",
    conclusion: "Detrás de cada aplicación hay código, pero también hay datos que le dan valor. Entender cómo se conectan programación, bases de datos y análisis es lo que permite construir tecnología útil.",
    puntos: ["El código genera y consume datos.", "Las decisiones del futuro se apoyan en datos bien gestionados.", "Un perfil que combina desarrollo y datos es muy valioso."],
    reto: "Reforzar mis bases de datos y conectarlas con un proyecto propio de desarrollo."
  },
  {
    dia: "vie", hora: "14:15", tipo: "magistral", asistio: true, foto: "vie6.jpg",
    titulo: "Más Allá del Producto: Personas, Procesos e Innovación",
    ponente: "I.T.I.C. Edith Calva Pacheco", lugar: "Cancha techada de la UTXJ",
    conclusion: "Un buen producto no depende solo de la tecnología: también del equipo, de los procesos y de entender a las personas que lo usan. La innovación surge cuando se combinan las tres cosas.",
    puntos: ["Las personas son el centro del producto.", "Procesos claros hacen que los equipos trabajen mejor.", "Innovar es resolver problemas reales."],
    reto: "Practicar el trabajo en equipo y la comunicación en mis próximos proyectos grupales."
  },
  {
    dia: "vie", hora: "15:00", tipo: "magistral", asistio: true, foto: "vie7.jpg",
    titulo: "Ecosistemas Digitales",
    ponente: "M.B.A. Perla Salcedo Sánchez", lugar: "Cancha techada de la UTXJ",
    conclusion: "Las empresas hoy funcionan como ecosistemas: plataformas, clientes, aliados y tecnología conectados entre sí. Como futuro profesional de TI debo pensar en cómo mi trabajo se integra con el de otros.",
    puntos: ["Los ecosistemas digitales conectan servicios y personas.", "La colaboración entre actores genera más valor que trabajar aislado.", "La transformación digital es una oportunidad de negocio y de empleo."],
    reto: "Identificar el ecosistema digital de una empresa local y proponer una mejora tecnológica."
  }
];
