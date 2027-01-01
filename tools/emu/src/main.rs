//! 흐물 배달 에뮬레이터. 표준 입력으로 JSON 명령을 한 줄씩 받아 Luau 쪽 __cmd 로 넘기고 결과를 한 줄로 돌려준다.
//! `emu run <파일.luau> [인자…]` 는 순수 Luau 파일을 그냥 실행한다(규칙 시험용).
mod place;
mod terrain;
use mlua::{chunk::Compiler, Function, Lua, LuaSerdeExt, MultiValue, Table, Value, Vector};
use std::io::{BufRead, Write};
use std::path::{Path, PathBuf};
use std::time::Instant;

fn err<E: std::fmt::Display>(e: E) -> mlua::Error { mlua::Error::runtime(e.to_string()) }

fn host(lua: &Lua, root: &Path) -> mlua::Result<Table> {
    let h = lua.create_table()?;
    let abs = { let root = root.to_path_buf(); move |p: &str| -> PathBuf { let q = Path::new(p); if q.is_absolute() { q.to_path_buf() } else { root.join(q) } } };
    let a = abs.clone(); h.set("read", lua.create_function(move |lua, p: String| lua.create_string(std::fs::read(a(&p)).map_err(|e| err(format!("{p}: {e}")))?))?)?;
    let a = abs.clone(); h.set("exists", lua.create_function(move |_, p: String| Ok(a(&p).exists()))?)?;
    let a = abs.clone(); h.set("isdir", lua.create_function(move |_, p: String| Ok(a(&p).is_dir()))?)?;
    let a = abs.clone(); h.set("write", lua.create_function(move |_, (p, s): (String, mlua::LuaString)| { let f = a(&p); if let Some(d) = f.parent() { std::fs::create_dir_all(d).map_err(err)?; } std::fs::write(f, s.as_bytes()).map_err(err) })?)?;
    let a = abs.clone(); h.set("list", lua.create_function(move |_, p: String| { let mut v: Vec<String> = std::fs::read_dir(a(&p)).map_err(|e| err(format!("{p}: {e}")))?.filter_map(|e| e.ok()).map(|e| e.file_name().to_string_lossy().to_string()).collect(); v.sort(); Ok(v) })?)?;
    h.set("json", lua.create_function(|lua, v: Value| { let s = serde_json::to_string(&v).map_err(err)?; lua.create_string(s) })?)?;
    h.set("unjson", lua.create_function(|lua, s: mlua::LuaString| { let v: serde_json::Value = serde_json::from_slice(&s.as_bytes()).map_err(err)?; lua.to_value_with(&v, mlua::serde::SerializeOptions::new().serialize_none_to_null(false).serialize_unit_to_null(false)) })?)?;
    h.set("load", lua.create_function(|lua, (src, name, env): (mlua::LuaString, String, Option<Table>)| { let c = lua.load(src.as_bytes().to_vec()).set_name(format!("={name}")); match env { Some(e) => c.set_environment(e).into_function(), None => c.into_function() } })?)?;
    h.set("vecmeta", lua.create_function(|lua, t: Table| { lua.set_type_metatable::<Vector>(Some(t)); Ok(()) })?)?;
    let t0 = Instant::now(); h.set("now", lua.create_function(move |_, ()| Ok(t0.elapsed().as_secs_f64()))?)?;
    h.set("log", lua.create_function(|_, s: String| { eprintln!("{s}"); Ok(()) })?)?;
    h.set("mem", lua.create_function(|lua, ()| Ok(lua.used_memory()))?)?;
    let a = abs.clone(); h.set("save_model", lua.create_function(move |_, (path, v): (String, Value)| { let j = serde_json::to_value(&v).map_err(err)?; place::save(&a(&path), &j).map_err(err) })?)?;
    let a = abs.clone(); h.set("load_model", lua.create_function(move |lua, path: String| { let j = place::load(&a(&path)).map_err(err)?; lua.to_value_with(&j, mlua::serde::SerializeOptions::new().serialize_none_to_null(false).serialize_unit_to_null(false)) })?)?;
    h.set("b64", lua.create_function(|_, b: mlua::Buffer| { const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; let v = b.to_vec(); let mut o = String::with_capacity(v.len() * 4 / 3 + 4);
        for c in v.chunks(3) { let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32; for i in 0..4 { if i <= c.len() { o.push(T[(n >> (18 - 6 * i) & 63) as usize] as char) } else { o.push('=') } } } Ok(o) })?)?;
    terrain::register(lua, &h, abs)?;
    Ok(h)
}

fn main() -> mlua::Result<()> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let root = std::env::var("EMU_ROOT").map(PathBuf::from).unwrap_or_else(|_| std::env::current_dir().unwrap());
    let lua = Lua::new();
    #[cfg(not(target_os = "emscripten"))] if std::env::var("EMU_NOJIT").is_err() { lua.enable_jit(true); }
    lua.set_compiler(Compiler::new().set_optimization_level(2).set_debug_level(1));
    let h = host(&lua, &root)?; lua.globals().set("host", h)?;
    lua.globals().set("print", lua.create_function(|_, a: MultiValue| { let s: Vec<String> = a.iter().map(|v| v.to_string().unwrap_or_default()).collect(); println!("{}", s.join("\t")); Ok(()) })?)?;
    let fail = |e: mlua::Error| { eprintln!("{e}"); std::process::exit(1) };
    if args.first().map(|s| s == "run").unwrap_or(false) {
        let f = &args[1]; lua.globals().set("args", args[2..].to_vec())?;
        // 순수 Luau용 require: 파일 기준 상대 경로 "./x"
        let src = std::fs::read(f).map_err(err)?;
        let boot = std::fs::read(root.join("tools/emu/rt/pure.luau")).map_err(err)?;
        let req: Function = lua.load(boot).set_name("=pure").eval()?;
        if let Err(e) = req.call::<()>((f.clone(), lua.create_string(&src)?)) { fail(e) }
        return Ok(());
    }
    let boot = std::fs::read(root.join("tools/emu/rt/boot.luau")).map_err(err)?;
    let cmd: Function = match lua.load(boot).set_name("=boot").eval() { Ok(f) => f, Err(e) => return Ok(fail(e)) };
    #[cfg(target_os = "emscripten")] { web::CMD.with(|c| *c.borrow_mut() = Some((cmd, lua))); return Ok(()); }
    #[cfg(not(target_os = "emscripten"))] serve(cmd)
}

/// 브라우저(WebAssembly)에서는 표준 입출력 대신 함수 하나로 명령을 주고받는다.
#[cfg(target_os = "emscripten")]
mod web {
    use std::cell::RefCell;
    thread_local! { pub static CMD: RefCell<Option<(mlua::Function, mlua::Lua)>> = const { RefCell::new(None) }; static OUT: RefCell<Vec<u8>> = const { RefCell::new(Vec::new()) }; }
    #[no_mangle] pub extern "C" fn emu_buf(n: usize) -> *mut u8 { OUT.with(|o| { let mut o = o.borrow_mut(); o.clear(); o.resize(n, 0); o.as_mut_ptr() }) }
    #[no_mangle] pub extern "C" fn emu_ptr() -> *const u8 { OUT.with(|o| o.borrow().as_ptr()) }
    /// emu_buf 에 넣어 둔 JSON 명령을 실행하고 답의 길이를 돌려준다. 답은 emu_ptr 에 있다.
    #[no_mangle] pub extern "C" fn emu_cmd() -> usize {
        let line = OUT.with(|o| std::mem::take(&mut *o.borrow_mut()));
        let r = CMD.with(|c| { let c = c.borrow(); let (f, lua) = c.as_ref().unwrap(); f.call::<mlua::LuaString>(lua.create_string(&line)?) });
        let v = match r { Ok(s) => s.as_bytes().to_vec(), Err(e) => serde_json::json!({"error": e.to_string()}).to_string().into_bytes() };
        let n = v.len(); OUT.with(|o| *o.borrow_mut() = v); n
    }
}

#[cfg(not(target_os = "emscripten"))]
fn serve(cmd: Function) -> mlua::Result<()> {
    let out = std::io::stdout(); println!("{{\"ready\":true}}"); out.lock().flush().ok();
    for line in std::io::stdin().lock().lines() {
        let line = line.map_err(err)?; if line.trim().is_empty() { continue; }
        let r: mlua::Result<mlua::LuaString> = cmd.call(line);
        let mut o = out.lock();
        match r { Ok(s) => { o.write_all(&s.as_bytes()).ok(); } Err(e) => { let j = serde_json::json!({"error": e.to_string()}); write!(o, "{j}").ok(); } }
        o.write_all(b"\n").ok(); o.flush().ok();
    }
    Ok(())
}
