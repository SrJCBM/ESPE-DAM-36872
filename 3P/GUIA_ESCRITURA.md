# Guía de escritura para los informes del 3P

Esta guía reúne las indicaciones de la ingeniera y los errores encontrados en los `.tex` del primer parcial. Sirve para redactar los próximos informes y para revisarlos antes de la entrega.

**Archivos revisados**

| Clave | Archivo |
| --- | --- |
| Informe 1.1 | [1P/Informe 1.1/main.tex](../1P/Informe%201.1/main.tex) |
| Informe 1.2 | [1P/Informe 1.2/Overleaf/main.tex](../1P/Informe%201.2/Overleaf/main.tex) |
| Tarea 1.1 | [1P/Tarea 1.1/Informe/main.tex](../1P/Tarea%201.1/Informe/main.tex) |

También se revisaron `Correccion_Ejercicio_2.tex`, que repite una sección de la Tarea 1.1, y `Informe 1.1/Referencias/main.tex`, que es una plantilla de otra materia (ver [sección 8](#8-qué-reutilizar-de-los-informes-anteriores)).

## 1. Reglas de la ingeniera

1. Respetar el formato pedido. En los talleres se acepta cualquier formato.
2. Escribir en prosa y en pasado, como el relato de algo que ya ocurrió.
3. Escribir en párrafos: una idea principal y varias ideas secundarias que la justifican.
4. Unir los párrafos con coherencia y secuencia lógica («de esta manera», «por consiguiente»).
5. Usar conectores gramaticales y citas integradas («de acuerdo con Fuertes (2026)»).
6. Numerar las figuras y las tablas en orden ascendente, ponerles rótulo y citarlas en el texto.
7. Listar las referencias al final y citarlas en el texto.
8. Evitar adverbios.
9. Evitar gerundios.
10. No usar adjetivos calificativos.
11. No escribir en primera persona, ni del singular ni del plural.
12. Incluir índice de figuras e índice de tablas.
13. No poner varios verbos en un mismo objetivo.

## 2. Objetivos: un solo verbo

**Fórmula:** un verbo en infinitivo + qué + con qué medio + para qué.

- El único infinitivo es el primero. La finalidad se escribe con un sustantivo: «para la emisión de», «para la validación de».
- Si hay dos acciones unidas por «y», se convierte una en sustantivo o se separan en dos objetivos.
- El verbo debe poder comprobarse: configurar, implementar, calcular, verificar, documentar. Se evitan «conocer», «entender» y «aprender».
- Cada objetivo específico aporta al general, y cada conclusión responde a un objetivo.

### Correcciones a los objetivos entregados

| Informe | Se escribió | Problema | Versión corregida |
| --- | --- | --- | --- |
| 1.1, general | «Configurar un entorno de desarrollo de aplicaciones móviles con Flutter y Android Studio en Windows, y comprobar su funcionamiento mediante la ejecución de una aplicación en Android.» | Dos verbos | Configurar un entorno de desarrollo de aplicaciones móviles en Windows con Flutter y Android Studio, mediante la instalación de sus componentes y la ejecución de una aplicación en Android. |
| 1.1, específico 6 | «Documentar cada comprobación con capturas y registrar las incidencias encontradas.» | Dos verbos | Documentar las comprobaciones y las incidencias del entorno mediante capturas de pantalla. |
| 1.2, general | «Desarrollar una aplicación móvil de simulación de recargas electrónicas mediante Flutter, MVC y Atomic Design, con tema propio, rutas y validación de entradas, para organizar la lógica de negocio y generar comprobantes verificables de las operaciones.» | Tres verbos y demasiados detalles | Desarrollar una aplicación móvil de simulación de recargas electrónicas con Flutter, mediante MVC y Atomic Design, para la emisión de comprobantes de cada operación. |
| 1.2, específico 3 | «Capturar teléfono, operadora, valor de recarga y forma de pago mediante controles adecuados.» | «Adecuados» es un adjetivo que no se puede medir | Capturar los datos de la recarga mediante campos de texto y listas de selección. |
| 1.2, específico 4 | «Calcular comisiones diferenciadas y el total a pagar, con redondeo explícito a centavos.» | Segundo infinitivo y adjetivos | Calcular la comisión por operadora y el total de la recarga, con redondeo al centavo. |
| 1.2, específico 5 | «Presentar un comprobante y permitir una nueva operación o el cierre de sesión.» | Dos verbos | Presentar el comprobante de la operación con las opciones de nueva recarga y cierre de sesión. |
| Tarea 1.1, general | «Desarrollar una aplicación móvil con Flutter y Dart mediante pantallas, rutas y ciclos, para resolver los cinco problemas asignados al NRC 36872.» | Dos verbos | Desarrollar una aplicación móvil con Flutter y Dart, mediante pantallas, rutas y ciclos, para la resolución de los cinco problemas asignados al NRC 36872. |
| Tarea 1.1, específico 2 | «Implementar los cálculos y validar los datos ingresados.» | Dos verbos | Implementar los cálculos de los cinco ejercicios con validación de los datos de entrada. |
| Tarea 1.1, específico 3 | «Comprobar resultados y representar los algoritmos de los ejercicios 1 y 2.» | Dos objetivos en uno | (a) Comprobar los resultados de los ejercicios mediante pruebas. (b) Representar los algoritmos de los ejercicios 1 y 2 mediante pseudocódigo y diagramas. |

## 3. Otros errores encontrados

Los números indican la línea del `.tex`. El conteo excluye código, comentarios y bibliografía.

| Error | Informe 1.1 | Informe 1.2 | Tarea 1.1 |
| --- | --- | --- | --- |
| Adverbios en *-mente* | 11 | 9 | 1 |
| Gerundios | 0 | 2 (169 y 197) | 1 (164) |
| Tiempo verbal | «Se debe» y «se puede» como manual (198 a 273) | Presente en casi todo el texto | Pasado, salvo las evidencias (149 a 170) |
| Tablas y figuras que el texto no cita | Tabla de incidencias (349) | Tabla de reglas (231), estructura de carpetas (251) y tabla de cumplimiento (383) | La tabla y las seis figuras |
| Índices de figuras y tablas | Sí | Sí | Faltan |
| Primera persona | No aparece | No aparece | No aparece |

En el Informe 1.2 las tablas 3, 4 y 5 se citaron con el número escrito a mano (388, 391 y 392) y solo dentro de otra tabla. Si se agrega una tabla antes, esos números quedan mal.

### Tiempo verbal

El informe cuenta lo que se hizo. No da instrucciones al lector.

| Se escribió | Versión corregida |
| --- | --- |
| «El presente informe documenta el desarrollo de» (1.2, 136) | El informe documentó el desarrollo de |
| «se debe instalar Git para Windows desde su distribución oficial y abrir una nueva terminal» (1.1, 202) | Se instaló Git para Windows desde su distribución oficial y se abrió una terminal. |
| «La segunda pantalla solicita número telefónico, operadora, valor en dólares y forma de pago.» (1.2, 299) | La segunda pantalla solicitó número telefónico, operadora, valor en dólares y forma de pago. |
| «el capital se actualiza año a año con interés compuesto del 15\%» (Tarea 1.1, 170) | El capital se actualizó cada año con interés compuesto del 15 %. |

Para las definiciones del marco teórico, el pasado se logra con la cita como sujeto: «Flutter (s. f.) definió los widgets como la descripción de una parte de la interfaz».

Un paso se narra en pasado solo si se realizó. Si no se hizo, se omite o se declara como límite del trabajo.

### Gerundios

| Se escribió | Versión corregida |
| --- | --- |
| «MAUI utilizando encuestas» (1.2, 169) | MAUI mediante encuestas |
| «utilizando el tipo \texttt{int} de Dart» (1.2, 197) | con el tipo `int` de Dart |
| «se calcula el sueldo bruto semanal multiplicando las horas trabajadas por el pago por hora» (Tarea 1.1, 164) | Se calculó el sueldo bruto semanal como el producto de las horas trabajadas y el pago por hora |

Reemplazos: «mediante», «con», «a través de», «lo que permitió», «y» + verbo en pasado.

### Adverbios

| Se escribió | Versión corregida |
| --- | --- |
| «Posteriormente, se debe comprobar» (1.1, 240) | Luego de la instalación, se comprobó |
| «Aproximadamente 28 GB» (1.1, 186) | El valor medido, por ejemplo 28,3 GB |
| «finalizaron correctamente» (1.1, 352) | finalizaron sin errores |
| «las versiones efectivamente utilizadas» (1.1, 368) | las versiones utilizadas |
| «los campos, selectores y rutas responden correctamente» (1.2, 163) | los campos, selectores y rutas respondieron según los criterios de prueba |
| «se capturaron directamente desde la interfaz» (1.2, 370) | se capturaron desde la interfaz |
| «Se compartió únicamente el formulario visual» (Tarea 1.1, 96) | Se compartió el formulario visual |

En la mayoría de los casos basta con borrar el adverbio. También conviene reducir «muy», «más», «también», «además» y «todavía». La palabra «no» se conserva cuando informa un límite o un resultado.

### Adjetivos calificativos

Se eliminan los que opinan y se conservan los que clasifican o forman parte de un término técnico («sistema operativo», «prueba unitaria», «dispositivo virtual»).

| Se escribió | Versión corregida |
| --- | --- |
| «Captura real de» (1.1, 207 y 277) | Captura de |
| «resultados sencillos» (Tarea 1.1, 70) | resultados |
| «conserva una apariencia consistente» (1.2, 187) | Aplicó los mismos colores y tipografía en las tres pantallas |

Regla práctica: el adjetivo se cambia por un dato. En lugar de «una aplicación rápida» se escribe «una aplicación que abrió en 2 segundos», siempre que se haya medido.

## 4. Persona gramatical

- **Usar:** «se desarrolló», «se comprobó», «el grupo registró», «los resultados mostraron».
- **No usar:** «desarrollamos», «hicimos», «nuestro proyecto», «pudimos», «me permitió».

## 5. Cómo armar un párrafo

1. **Idea principal:** qué se hizo o qué se afirma.
2. **Ideas secundarias:** por qué, cómo o con qué evidencia. Aquí van las citas y las figuras.
3. **Cierre o enlace:** la consecuencia, que prepara el párrafo siguiente.

**Ejemplo**

> La aplicación se organizó con el patrón Modelo Vista Controlador. De acuerdo con MDN Web Docs (s. f.), este patrón separó los datos, la presentación y el control de las acciones del usuario. En el proyecto, los controladores validaron las entradas y las vistas presentaron los resultados, como se observó en la Figura 2.
>
> Por consiguiente, las reglas de cálculo se comprobaron sin abrir la interfaz. Las pruebas unitarias cubrieron los límites del monto, las tasas por operadora y el redondeo.

El primer párrafo presenta la organización. El segundo empieza con un conector y desarrolla su consecuencia.

### Conectores

| Función | Conectores |
| --- | --- |
| Citar | de acuerdo con, según, en concordancia con |
| Consecuencia | por consiguiente, de esta manera, por lo tanto, en consecuencia |
| Causa | debido a, puesto que, dado que |
| Secuencia | en primer lugar, a continuación, luego de, por último |
| Contraste | sin embargo, en cambio, por el contrario |
| Adición | asimismo, a su vez, de igual forma |
| Cierre | en síntesis, en conclusión |

No se repite el mismo conector en párrafos seguidos.

### Listas

El procedimiento y los trabajos relacionados se escriben en párrafos. La Tarea 1.1 los presentó como listas numeradas. La lista se reserva para los objetivos. Para conclusiones y recomendaciones conviene confirmar con la ingeniera si acepta lista o pide párrafos.

## 6. Figuras, tablas y referencias

Cada figura o tabla necesita cuatro cosas: número, rótulo, mención en el texto **antes** de aparecer y una frase que explique qué muestra.

```latex
La Figura~\ref{fig:acceso} mostró los campos de usuario y contraseña
de la pantalla de inicio de sesión.

\begin{figure}[H]
\caption{Pantalla de inicio de sesión}\label{fig:acceso}
{\centering\includegraphics[width=.6\linewidth]{images/01_acceso.png}\par}
\noindent\textit{Nota.} Captura de la aplicación en el emulador Android.
\end{figure}
```

- Se usa siempre `\ref`. No se escribe «Tabla 3» a mano.
- El `\label` va después del `\caption`.
- No se escribe «la siguiente figura» ni «la imagen de abajo».
- El rótulo nombra el contenido y no lleva gerundios: «Salida del comando», no «mostrando la salida».
- Los rótulos se colocan siempre en la misma posición. Los informes 1.1 y 1.2 los pusieron arriba; la Tarea 1.1 puso los de las figuras abajo.

Índices, después de la portada:

```latex
\tableofcontents
\clearpage
\listoffigures
\clearpage
\listoftables
\clearpage
```

Citas con `natbib`:

| Uso | Comando | Resultado |
| --- | --- | --- |
| Autor dentro de la frase | `De acuerdo con \citet{rieger2019}, ...` | De acuerdo con Rieger y Majchrzak (2019), ... |
| Autor al final de la frase | `... \citep{rieger2019}.` | ... (Rieger y Majchrzak, 2019). |

Toda referencia de la lista final se cita en el texto y toda cita aparece en la lista. Los tres informes cumplieron esta regla.

## 7. Revisión antes de entregar

**Objetivos**
- [ ] Cada objetivo tiene un solo verbo en infinitivo.
- [ ] Cada conclusión responde a un objetivo.

**Redacción**
- [ ] El texto está en pasado y en tercera persona o forma impersonal.
- [ ] No quedan «se debe» ni «se puede» en el procedimiento.
- [ ] No hay gerundios ni adverbios en *-mente*.
- [ ] Los adjetivos que opinan se eliminaron o se cambiaron por datos.
- [ ] Cada párrafo tiene una idea principal y se enlaza con el anterior.

**Figuras, tablas y referencias**
- [ ] Cada figura y tabla tiene rótulo y se cita con `\ref`.
- [ ] Están los índices de contenidos, figuras y tablas.
- [ ] Las citas y la lista de referencias coinciden.
- [ ] El PDF no muestra `??` ni recuadros de «Captura pendiente».

### Búsqueda rápida de errores

Desde la carpeta del informe, en PowerShell:

```powershell
Select-String -Path main.tex -Encoding UTF8 -Pattern '\w+mente\b|\w+(ando|iendo|yendo)\b|ándo|iéndo|\bse (debe|puede)n?\b|\b(nuestr[oa]s?|nosotros)\b'
```

El resultado es una lista para revisar, no un veredicto: también aparecen palabras como «cuando» y «comando», que son válidas.

### Texto para pedir ayuda a una IA

> Redacta esta sección en español, en pasado y en forma impersonal. Usa párrafos con una idea principal e ideas secundarias que la justifiquen, unidos con conectores. No uses gerundios, adverbios terminados en -mente, adjetivos calificativos ni primera persona. Cada objetivo lleva un solo verbo en infinitivo. Cita cada figura y tabla con `\ref` antes de que aparezca. No inventes datos, resultados ni referencias: marca con [COMPLETAR] lo que falte.

## 8. Qué reutilizar de los informes anteriores

- **Preámbulo y portada:** los del Informe 1.2, que ya incluyen los tres índices, los rótulos y las citas. Se actualizan título, número, fecha y autores.
- **Redacción en pasado:** la introducción y el procedimiento de la Tarea 1.1 son el modelo más cercano a lo pedido.
- **No copiar el texto de `Informe 1.1/Referencias/main.tex`:** pertenece a otra materia, y sus objetivos juntan varios verbos («identifique», «cree», «elimine», «gestionar»). También usa gerundios en los rótulos.
