//! 로블록스 지형 흉내: 4스터드 칸마다 재료와 채움(0~1), 물은 따로 둔다. 겉면은 surface nets로 뽑아 뷰어에 넘긴다.
use mlua::{Lua, Table};
use std::cell::RefCell;
use std::collections::HashMap;
use std::path::PathBuf;
use std::rc::Rc;
const N: i32 = 32;
#[derive(Clone)]
struct Chunk { mat: Vec<u8>, occ: Vec<u8>, wat: Vec<u8> }
#[derive(Default)]
struct Grid { c: HashMap<(i32, i32, i32), Chunk>, rev: u32 }
const WATER: u8 = 1; // 뷰어 쪽 재료 번호: 0 공기, 1 물
fn at(x: i32, y: i32, z: i32) -> ((i32, i32, i32), usize) { ((x.div_euclid(N), y.div_euclid(N), z.div_euclid(N)), (x.rem_euclid(N) + N * (y.rem_euclid(N) + N * z.rem_euclid(N))) as usize) }
impl Grid {
    fn set(&mut self, x: i32, y: i32, z: i32, m: u8, o: f32) {
        let (k, i) = at(x, y, z); let n = (N * N * N) as usize;
        if m == 0 || o <= 0.0 { if let Some(c) = self.c.get_mut(&k) { c.mat[i] = 0; c.occ[i] = 0; c.wat[i] = 0; } return; }
        let c = self.c.entry(k).or_insert_with(|| Chunk { mat: vec![0; n], occ: vec![0; n], wat: vec![0; n] });
        let q = (o.clamp(0.0, 1.0) * 255.0).round() as u8;
        if m == WATER { if c.mat[i] == 0 { c.wat[i] = q; } else if c.occ[i] < 255 { c.wat[i] = 255; } }
        else { c.mat[i] = m; c.occ[i] = q; if q == 255 { c.wat[i] = 0; } }
    }
    fn get(&self, x: i32, y: i32, z: i32) -> (u8, u8, u8) { let (k, i) = at(x, y, z); self.c.get(&k).map(|c| (c.mat[i], c.occ[i], c.wat[i])).unwrap_or((0, 0, 0)) }
}
pub fn register(lua: &Lua, h: &Table, abs: impl Fn(&str) -> PathBuf + Clone + 'static) -> mlua::Result<()> {
    let g = Rc::new(RefCell::new(Grid::default()));
    let t = lua.create_table()?;
    let q = g.clone(); t.set("clear", lua.create_function(move |_, ()| { q.borrow_mut().c.clear(); q.borrow_mut().rev += 1; Ok(()) })?)?;
    let q = g.clone(); t.set("set", lua.create_function(move |_, (x, y, z, m, o): (i32, i32, i32, u8, f32)| { let mut g = q.borrow_mut(); g.rev += 1; g.set(x, y, z, m, o); Ok(()) })?)?;
    // 재료·채움·물을 한꺼번에 (WriteVoxelChannels)
    let q = g.clone(); t.set("set2", lua.create_function(move |_, (x, y, z, m, o, w): (i32, i32, i32, u8, f32, f32)| { let mut g = q.borrow_mut(); g.rev += 1; let (k, i) = at(x, y, z); let n = (N * N * N) as usize; if m == 0 && w <= 0.0 { if let Some(c) = g.c.get_mut(&k) { c.mat[i] = 0; c.occ[i] = 0; c.wat[i] = 0; } return Ok(()); }
        let c = g.c.entry(k).or_insert_with(|| Chunk { mat: vec![0; n], occ: vec![0; n], wat: vec![0; n] }); let o8 = if m == 0 { 0 } else { (o.clamp(0.0, 1.0) * 255.0).round() as u8 }; c.mat[i] = if o8 == 0 { 0 } else { m }; c.occ[i] = o8; c.wat[i] = (w.clamp(0.0, 1.0) * 255.0).round() as u8; Ok(()) })?)?;
    let q = g.clone(); t.set("get", lua.create_function(move |_, (x, y, z): (i32, i32, i32)| { let (m, o, w) = q.borrow().get(x, y, z); Ok((m, o as f32 / 255.0, w as f32 / 255.0)) })?)?;
    // 돌아간 상자 채우기: 가운데, 세 축, 반크기 (칸 안을 4x4x4로 찍어 채움을 구한다)
    let q = g.clone(); t.set("block", lua.create_function(move |_, (c, x, y, z, hs, m): (mlua::Vector, mlua::Vector, mlua::Vector, mlua::Vector, mlua::Vector, u8)| {
        let v = |v: mlua::Vector| [v.x() as f64, v.y() as f64, v.z() as f64]; let (c, ax, hs) = (v(c), [v(x), v(y), v(z)], v(hs)); let mut g = q.borrow_mut(); g.rev += 1;
        let ext: Vec<f64> = (0..3).map(|i| (0..3).map(|a| ax[a][i].abs() * hs[a]).sum()).collect();
        let lo: Vec<i32> = (0..3).map(|i| ((c[i] - ext[i]) / 4.0).floor() as i32).collect(); let hi: Vec<i32> = (0..3).map(|i| ((c[i] + ext[i]) / 4.0).ceil() as i32).collect();
        let axis = (0..3).all(|a| ax[a].iter().filter(|q| q.abs() > 1e-6).count() == 1);
        for iz in lo[2]..hi[2] { for iy in lo[1]..hi[1] { for ix in lo[0]..hi[0] {
            let o = if axis { let mut o = 1.0; for (i, k) in [ix, iy, iz].iter().enumerate() { let a = (*k as f64 * 4.0).max(c[i] - ext[i]); let b = (*k as f64 * 4.0 + 4.0).min(c[i] + ext[i]); o *= ((b - a) / 4.0).clamp(0.0, 1.0); } o }
            else { let mut n = 0; for s in 0..64 { let p = [ix as f64 * 4.0 + (s % 4) as f64 + 0.5 - c[0], iy as f64 * 4.0 + (s / 4 % 4) as f64 + 0.5 - c[1], iz as f64 * 4.0 + (s / 16) as f64 + 0.5 - c[2]]; if (0..3).all(|a| (p[0] * ax[a][0] + p[1] * ax[a][1] + p[2] * ax[a][2]).abs() <= hs[a]) { n += 1; } } n as f64 / 64.0 };
            if o > 0.0 { if m == 0 { let (om, oo, _) = g.get(ix, iy, iz); let r = oo as f64 / 255.0 * (1.0 - o); g.set(ix, iy, iz, if r > 0.01 { om } else { 0 }, r as f32); } else { let (om, oo, _) = g.get(ix, iy, iz); if m != WATER && om != 0 && oo as f64 / 255.0 > o { continue; } g.set(ix, iy, iz, m, o as f32); } }
        } } } Ok(()) })?)?;
    let q = g.clone(); t.set("ball", lua.create_function(move |_, (c, r, m): (mlua::Vector, f64, u8)| { let mut g = q.borrow_mut(); g.rev += 1; let c = [c.x() as f64, c.y() as f64, c.z() as f64]; let lo = |i: usize| ((c[i] - r) / 4.0).floor() as i32 - 1; let hi = |i: usize| ((c[i] + r) / 4.0).ceil() as i32 + 1;
        for z in lo(2)..hi(2) { for y in lo(1)..hi(1) { for x in lo(0)..hi(0) { let d = ((x as f64 * 4.0 + 2.0 - c[0]).powi(2) + (y as f64 * 4.0 + 2.0 - c[1]).powi(2) + (z as f64 * 4.0 + 2.0 - c[2]).powi(2)).sqrt(); let o = ((r - d) / 4.0 + 0.5).clamp(0.0, 1.0); if o > 0.0 { if m == 0 { let (om, oo, _) = g.get(x, y, z); let k = oo as f64 / 255.0 * (1.0 - o); g.set(x, y, z, if k > 0.01 { om } else { 0 }, k as f32); } else { let (om, oo, _) = g.get(x, y, z); if om != 0 && oo as f64 / 255.0 > o { continue; } g.set(x, y, z, m, o as f32); } } } } } Ok(()) })?)?;
    let q = g.clone(); t.set("rev", lua.create_function(move |_, ()| Ok(q.borrow().rev))?)?;
    // 겉면 뽑기 → 이진 파일: [u32 정점 수, u32 삼각형 수, u32 물 정점 수, u32 물 삼각형 수] 정점(x,y,z,nx,ny,nz,재료) 삼각형(u32×3)
    let q = g.clone(); t.set("mesh", lua.create_function(move |_, (path, x0, y0, z0, x1, y1, z1): (String, i32, i32, i32, i32, i32, i32)| {
        let g = q.borrow(); let mut out: Vec<u8> = vec![]; let mut parts = vec![];
        for water in [false, true] {
            let (nx, ny, nz) = ((x1 - x0) as usize, (y1 - y0) as usize, (z1 - z0) as usize); let mut d = vec![0f32; nx * ny * nz]; let mut mt = vec![0u8; nx * ny * nz];
            for z in 0..nz { for y in 0..ny { for x in 0..nx { let (m, o, w) = g.get(x0 + x as i32, y0 + y as i32, z0 + z as i32); let i = x + nx * (y + ny * z); if water { d[i] = if m != 0 && o > 110 { 1.0 } else { w as f32 / 255.0 }; mt[i] = if w > 0 { 1 } else { 0 }; } else { d[i] = o as f32 / 255.0; mt[i] = m; } } } }
            let (mut v, mut t): (Vec<[f32; 7]>, Vec<[u32; 3]>) = (vec![], vec![]); let mut id = vec![u32::MAX; nx * ny * nz]; let iso = 0.5f32;
            let ix = |x: usize, y: usize, z: usize| x + nx * (y + ny * z);
            for z in 0..nz - 1 { for y in 0..ny - 1 { for x in 0..nx - 1 {
                let c: [f32; 8] = std::array::from_fn(|i| d[ix(x + (i & 1), y + (i >> 1 & 1), z + (i >> 2 & 1))]); let s = c.iter().filter(|q| **q >= iso).count(); if s == 0 || s == 8 { continue; }
                let mut p = [0f32; 3]; let mut n = 0.0; for (a, b) in [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)] { let (u, w) = (c[a], c[b]); if (u >= iso) != (w >= iso) { let k = (iso - u) / (w - u); for i in 0..3 { let (pa, pb) = ((a >> i & 1) as f32, (b >> i & 1) as f32); p[i] += pa + (pb - pa) * k; } n += 1.0; } }
                for q in p.iter_mut() { *q /= n; }
                let gr = |i: usize| { let mut s = 0.0; for k in 0..8 { s += if k >> i & 1 == 1 { c[k] } else { -c[k] }; } s }; let mut nn = [-gr(0), -gr(1), -gr(2)]; let l = (nn[0] * nn[0] + nn[1] * nn[1] + nn[2] * nn[2]).sqrt().max(1e-6); for q in nn.iter_mut() { *q /= l; }
                let mut cnt = [0f32; 64]; for i in 0..8 { let j = ix(x + (i & 1), y + (i >> 1 & 1), z + (i >> 2 & 1)); if mt[j] != 0 { cnt[mt[j] as usize & 63] += c[i] + if i >> 1 & 1 == 1 { 0.6 } else { 0.0 }; } } let m = (1..64).max_by(|a, b| cnt[*a].total_cmp(&cnt[*b])).unwrap();
                id[ix(x, y, z)] = v.len() as u32; v.push([((x0 + x as i32) as f32 + 0.5 + p[0]) * 4.0, ((y0 + y as i32) as f32 + 0.5 + p[1]) * 4.0, ((z0 + z as i32) as f32 + 0.5 + p[2]) * 4.0, nn[0], nn[1], nn[2], m as f32]);
            } } }
            for z in 1..nz - 1 { for y in 1..ny - 1 { for x in 1..nx - 1 { let a = d[ix(x, y, z)] >= iso;
                for (e, b) in [(0, d[ix(x + 1, y, z)] >= iso), (1, d[ix(x, y + 1, z)] >= iso), (2, d[ix(x, y, z + 1)] >= iso)] { if a == b { continue; }
                    let q = match e { 0 => [ix(x, y - 1, z - 1), ix(x, y, z - 1), ix(x, y, z), ix(x, y - 1, z)], 1 => [ix(x - 1, y, z - 1), ix(x - 1, y, z), ix(x, y, z), ix(x, y, z - 1)], _ => [ix(x - 1, y - 1, z), ix(x, y - 1, z), ix(x, y, z), ix(x - 1, y, z)] }.map(|i| id[i]); if q.contains(&u32::MAX) { continue; }
                    if a { t.push([q[0], q[1], q[2]]); t.push([q[0], q[2], q[3]]); } else { t.push([q[0], q[2], q[1]]); t.push([q[0], q[3], q[2]]); } } } } }
            if water { // 땅에 파묻힌 물 옆면은 버리고 수면만 남긴다
                t.retain(|k| { let n = k.iter().map(|i| v[*i as usize][4]).sum::<f32>() / 3.0; n > 0.2 && k.iter().all(|i| v[*i as usize][6] == 1.0) }); }
            parts.push((v, t));
        }
        for (v, t) in &parts { out.extend((v.len() as u32).to_le_bytes()); out.extend((t.len() as u32).to_le_bytes()); }
        for (v, t) in &parts { for p in v { for q in p { out.extend(q.to_le_bytes()); } } for k in t { for q in k { out.extend(q.to_le_bytes()); } } }
        let f = abs(&path); if let Some(d) = f.parent() { std::fs::create_dir_all(d).ok(); } std::fs::write(f, out).map_err(|e| mlua::Error::runtime(e.to_string()))?; Ok((parts[0].1.len(), parts[1].1.len())) })?)?;
    h.set("terrain", t)?; Ok(())
}
