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
