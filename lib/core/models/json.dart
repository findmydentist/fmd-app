typedef J = Map<String, dynamic>;

List<J> objs(Object? v) => (v as List? ?? const []).cast<J>();
List<String> strs(Object? v) => (v as List? ?? const []).cast<String>();
