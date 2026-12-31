extends RefCounted

const PROFILE_VERSION=7
const MAX_PROFILE_BYTES=2*1024*1024

static func replace(path:String, bytes:PackedByteArray)->bool:
 if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
  return false
 var temporary = path + ".tmp"
 var file = FileAccess.open(temporary, FileAccess.WRITE)
 if file == null:
  return false
 file.store_buffer(bytes)
 file.flush()
 var written = file.get_error() == OK
 file.close()
 return written and DirAccess.rename_absolute(temporary, path) == OK

static func read_knowledge(path:String)->Dictionary:
 if _newer_profile(path):return {"record":{},"recovered":false,"incompatible":true}
 var primary = _read_profile(path)
 if not primary.is_empty():
  return {"record": primary, "recovered": false}
 var backup = _read_profile(path + ".bak")
 return {"record": backup, "recovered": not backup.is_empty()}

static func write_knowledge(path:String, record:Dictionary)->bool:
 var previous = _read_profile(path)
 if not previous.is_empty() and not replace(path + ".bak", JSON.stringify(previous, "\t").to_utf8_buffer()):
  return false
 return replace(path, JSON.stringify(record, "\t").to_utf8_buffer())

static func _read_profile(path:String)->Dictionary:
 if not FileAccess.file_exists(path):
  return {}
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null or file.get_length()>MAX_PROFILE_BYTES:return {}
 file.close()
 var parser = JSON.new()
 if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
  return {}
 var record:Dictionary=parser.data
 if not safe_value(record):return {}
 var version=record.get("version",0)
 if not version is int and not version is float:return {}
 if version<0 or version>PROFILE_VERSION or version!=floorf(version):return {}
 for key in ["route","pending_binding","pending_anchor","window_mode"]:
  if record.has(key) and not record[key] is String:return {}
 for key in ["first_steps","recipes","trials","branch_failures"]:
  if record.has(key) and not record[key] is Dictionary:return {}
 for key in ["quick_pins","bound_essences","essences","anchors","rival_claims","spell_synergies"]:
  if record.has(key) and not record[key] is Array:return {}
 for key in ["furthest_night","master_volume","effects_volume"]:
  if record.has(key) and not (record[key] is int or record[key] is float):return {}
 return record

static func safe_value(value,depth:int=0)->bool:
 if depth>14:return false
 match typeof(value):
  TYPE_NIL,TYPE_BOOL:return true
  TYPE_INT:return value>=-1000000000000 and value<=1000000000000
  TYPE_FLOAT:return is_finite(value) and absf(value)<=1000000000000.0
  TYPE_STRING,TYPE_STRING_NAME:return String(value).length()<=8192
  TYPE_VECTOR2:return value.is_finite() and absf(value.x)<=1000000 and absf(value.y)<=1000000
  TYPE_COLOR:return is_finite(value.r) and is_finite(value.g) and is_finite(value.b) and is_finite(value.a)
  TYPE_ARRAY:
   if value.size()>2048:return false
   for item in value:
    if not safe_value(item,depth+1):return false
   return true
  TYPE_DICTIONARY:
   if value.size()>2048:return false
   for key in value:
    if not (key is String or key is StringName) or String(key).length()>128 or not safe_value(value[key],depth+1):return false
   return true
 return false

static func _newer_profile(path:String)->bool:
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null or file.get_length()>MAX_PROFILE_BYTES:return false
 var parser=JSON.new()
 if parser.parse(file.get_as_text())!=OK or not parser.data is Dictionary:return false
 var version=parser.data.get("version",0)
 return (version is int or version is float) and is_finite(version) and version>PROFILE_VERSION
