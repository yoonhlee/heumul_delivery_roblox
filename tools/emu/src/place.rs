//! Luau에서 넘어온 인스턴스 나무(JSON)를 진짜 .rbxm 으로 쓴다. 값은 ["형식", …] 꼴.
use rbx_dom_weak::{InstanceBuilder, WeakDom};
use rbx_types::*;
use serde_json::Value as J;
use std::path::Path;

fn n(v: &J, i: usize) -> f32 { v.get(i).and_then(J::as_f64).unwrap_or(0.0) as f32 }
fn val(v: &J) -> Result<Variant, String> {
    let k = v.get(0).and_then(J::as_str).ok_or("형식 없음")?;
    Ok(match k {
        "s" => Variant::String(v[1].as_str().unwrap_or("").to_string()),
        "b" => Variant::Bool(v[1].as_bool().unwrap_or(false)),
        "f" => Variant::Float32(n(v, 1)),
        "d" => Variant::Float64(v[1].as_f64().unwrap_or(0.0)),
        "i" => Variant::Int32(v[1].as_f64().unwrap_or(0.0) as i32),
        "l" => Variant::Int64(v[1].as_f64().unwrap_or(0.0) as i64),
        "e" => Variant::Enum(Enum::from_u32(v[1].as_u64().unwrap_or(0) as u32)),
        "v3" => Variant::Vector3(Vector3::new(n(v, 1), n(v, 2), n(v, 3))),
        "v2" => Variant::Vector2(Vector2::new(n(v, 1), n(v, 2))),
        "c3" => Variant::Color3(Color3::new(n(v, 1), n(v, 2), n(v, 3))),
        "u8" => Variant::Color3uint8(Color3uint8::new((n(v, 1) * 255.0).round() as u8, (n(v, 2) * 255.0).round() as u8, (n(v, 3) * 255.0).round() as u8)),
        "cf" => Variant::CFrame(CFrame::new(Vector3::new(n(v, 1), n(v, 2), n(v, 3)), Matrix3::new(Vector3::new(n(v, 4), n(v, 5), n(v, 6)), Vector3::new(n(v, 7), n(v, 8), n(v, 9)), Vector3::new(n(v, 10), n(v, 11), n(v, 12))))),
        "ud" => Variant::UDim(UDim::new(n(v, 1), n(v, 2) as i32)),
        "u2" => Variant::UDim2(UDim2::new(UDim::new(n(v, 1), n(v, 2) as i32), UDim::new(n(v, 3), n(v, 4) as i32))),
        "nr" => Variant::NumberRange(NumberRange::new(n(v, 1), n(v, 2))),
        "ns" => Variant::NumberSequence(NumberSequence { keypoints: v[1].as_array().unwrap().iter().map(|k| NumberSequenceKeypoint::new(n(k, 0), n(k, 1), n(k, 2))).collect() }),
        "cs" => Variant::ColorSequence(ColorSequence { keypoints: v[1].as_array().unwrap().iter().map(|k| ColorSequenceKeypoint::new(n(k, 0), Color3::new(n(k, 1), n(k, 2), n(k, 3)))).collect() }),
        "font" => Variant::Font(Font::new(v[1].as_str().unwrap_or(""), serde_json::from_value(v[2].clone()).map_err(|e| e.to_string())?, serde_json::from_value(v[3].clone()).map_err(|e| e.to_string())?)),
        "tags" => { let mut t = Tags::new(); for s in v[1].as_array().unwrap() { t.push(s.as_str().unwrap()); } Variant::Tags(t) }
        "attrs" => { let mut a = Attributes::new(); for (k, x) in v[1].as_object().unwrap() { a.insert(k.clone(), val(x)?); } Variant::Attributes(a) }
        "cid" => Variant::ContentId(v[1].as_str().unwrap_or("").into()),
        _ => return Err(format!("모르는 형식 {k}")),
    })
}
fn build(j: &J) -> Result<InstanceBuilder, String> {
    let mut b = InstanceBuilder::new(j["c"].as_str().ok_or("클래스 없음")?).with_name(j["n"].as_str().unwrap_or("?"));
    if let Some(p) = j["p"].as_object() { for (k, v) in p { b = b.with_property(k.as_str(), val(v).map_err(|e| format!("{}.{k}: {e}", j["n"]))?); } }
    if let Some(c) = j["k"].as_array() { for x in c { b = b.with_child(build(x)?); } }
    Ok(b)
}
pub fn save(path: &Path, j: &J) -> Result<(), String> {
    let dom = WeakDom::new(InstanceBuilder::new("DataModel").with_children(j.as_array().ok_or("배열이 아님")?.iter().map(build).collect::<Result<Vec<_>, _>>()?));
    if let Some(d) = path.parent() { std::fs::create_dir_all(d).map_err(|e| e.to_string())?; }
    let f = std::io::BufWriter::new(std::fs::File::create(path).map_err(|e| e.to_string())?);
    let kids = dom.root().children().to_vec();
    rbx_binary::to_writer(f, &dom, &kids).map_err(|e| e.to_string())
}

fn back(v: &Variant) -> Option<J> {
    use serde_json::json;
    Some(match v {
        Variant::String(s) => json!(["s", s]), Variant::Bool(b) => json!(["b", b]), Variant::Float32(f) => json!(["f", f]), Variant::Float64(f) => json!(["d", f]),
        Variant::Int32(i) => json!(["i", i]), Variant::Int64(i) => json!(["l", i]), Variant::Enum(e) => json!(["e", e.to_u32()]),
        Variant::Vector3(q) => json!(["v3", q.x, q.y, q.z]), Variant::Vector2(q) => json!(["v2", q.x, q.y]), Variant::Color3(c) => json!(["c3", c.r, c.g, c.b]),
        Variant::Color3uint8(c) => json!(["c3", c.r as f32 / 255.0, c.g as f32 / 255.0, c.b as f32 / 255.0]),
        Variant::CFrame(c) => { let (p, o) = (c.position, c.orientation); json!(["cf", p.x, p.y, p.z, o.x.x, o.x.y, o.x.z, o.y.x, o.y.y, o.y.z, o.z.x, o.z.y, o.z.z]) }
        Variant::UDim(u) => json!(["ud", u.scale, u.offset]), Variant::UDim2(u) => json!(["u2", u.x.scale, u.x.offset, u.y.scale, u.y.offset]), Variant::NumberRange(r) => json!(["nr", r.min, r.max]),
        Variant::NumberSequence(s) => json!(["ns", s.keypoints.iter().map(|k| json!([k.time, k.value, k.envelope])).collect::<Vec<_>>()]),
        Variant::ColorSequence(s) => json!(["cs", s.keypoints.iter().map(|k| json!([k.time, k.color.r, k.color.g, k.color.b])).collect::<Vec<_>>()]),
        Variant::Font(f) => json!(["font", f.family, serde_json::to_value(f.weight).ok()?, serde_json::to_value(f.style).ok()?]), Variant::Tags(t) => json!(["tags", t.iter().collect::<Vec<_>>()]),
        Variant::Attributes(a) => json!(["attrs", a.iter().filter_map(|(k, x)| back(x).map(|y| (k.clone(), y))).collect::<serde_json::Map<_, _>>()]), Variant::ContentId(c) => json!(["cid", c.as_str()]),
        _ => return None,
    })
}
fn dump(dom: &WeakDom, id: Ref) -> J {
    let i = dom.get_by_ref(id).unwrap(); let p: serde_json::Map<String, J> = i.properties.iter().filter_map(|(k, v)| back(v).map(|j| (k.to_string(), j))).collect();
    serde_json::json!({"c": i.class.as_str(), "n": i.name, "p": p, "k": i.children().iter().map(|c| dump(dom, *c)).collect::<Vec<_>>()})
}
pub fn load(path: &Path) -> Result<J, String> {
    let dom = rbx_binary::from_reader(std::io::BufReader::new(std::fs::File::open(path).map_err(|e| format!("{path:?}: {e}"))?)).map_err(|e| e.to_string())?;
    Ok(J::Array(dom.root().children().iter().map(|c| dump(&dom, *c)).collect()))
}
