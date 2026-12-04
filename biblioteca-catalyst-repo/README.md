# La Biblioteca de Catalyst · Lectura Crítica

Plataforma para alojar actividades en HTML. Los estudiantes entran con usuario y contraseña; el administrador
crea, habilita, deshabilita y borra estudiantes, sube nuevas actividades (archivos .html) sin tocar el código y
consulta los resultados.

## Instalación (una sola vez)

1. **Supabase:** crea un proyecto en supabase.com.
2. **Base de datos:** en *SQL Editor* pega y ejecuta `supabase/schema.sql`.
3. **Primer administrador:** en *Authentication > Users > Add user* crea
   `admin@biblioteca-catalyst.com` con tu contraseña y marca *Auto Confirm User*.
   Luego ejecuta en el SQL Editor la consulta `insert into public.profiles ...` que está al final de `schema.sql`.
   Entrarás a la plataforma con el usuario **admin**.
4. **Función de administración:** instala la CLI de Supabase y ejecuta
   `supabase link --project-ref TU_REF` y `supabase functions deploy admin-users`.
   (También puedes pegar `supabase/functions/admin-users/index.ts` en *Edge Functions > Create function*).
5. **Configuración:** edita `config.js` con la *Project URL* y la *anon key* (Project Settings > API).
6. **Publicación:** sube esta carpeta a un repositorio de GitHub y publícala con GitHub Pages
   (Settings > Pages), Cloudflare Pages o Netlify. Vercel Hobby no permite uso comercial.

## Uso diario

- **Estudiantes:** *Administrar > Estudiantes* para crear usuarios (usuario, contraseña, nombre, curso),
  deshabilitar o habilitar el acceso (calendario premium), cambiar clave o borrar.
- **Actividades:** *Administrar > Actividades > Subir*: título, descripción y el archivo .html. Aparece al instante.
  Puedes ocultarla (borrador) o borrarla.
- **Resultados:** *Administrar > Resultados*, con descarga en CSV.

## Cómo guarda resultados una actividad

Las actividades corren en un iframe aislado (sin acceso a la sesión del estudiante). Hablan con la plataforma así:

```js
// 1) Opcional: pedir los datos del estudiante (no hace falta registrarlo otra vez)
parent.postMessage({ type: "catalyst:hello" }, "*");
addEventListener("message", e => {
  if (e.data.type === "catalyst:user") { /* e.data.name, e.data.course, e.data.username */ }
});

// 2) Al terminar (o tras cada pregunta), enviar el resultado
parent.postMessage({ type: "catalyst:result", score: 42, max: 90, detail: { /* lo que quieras guardar */ } }, "*");
```

Cada envío crea un registro; el estudiante ve su mejor puntaje y el número de intentos.

## Seguridad

- Las reglas (RLS) del esquema impiden que un estudiante lea datos de otros o escriba resultados ajenos.
- Un estudiante deshabilitado pierde acceso a actividades, archivos y resultados, y su inicio de sesión se bloquea.
- La *service role key* solo vive dentro de la Edge Function; nunca se pone en el navegador.
- Sube únicamente actividades que hayas creado tú.
