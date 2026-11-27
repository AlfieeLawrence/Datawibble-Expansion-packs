import dwpack.Dw;
import java.util.*;

var out = new ArrayList<Map<String, Object>>();
for (var r : Dw.read("smoke_in")) {
    var m = new LinkedHashMap<String, Object>();
    m.put("id", r.get("id"));
    m.put("name", r.get("name"));
    m.put("doubled", Double.parseDouble(r.get("value")) * 2);
    out.add(m);
}
Dw.write("smoke_out", out);
Dw.tempSave("smoke_out", null);
System.out.println("roundtrip ok");
