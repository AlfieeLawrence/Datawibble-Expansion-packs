import scala.jdk.CollectionConverters._
import dwpack.Dw

val out = Dw.read("smoke_in").asScala.map { r =>
  val m = new java.util.LinkedHashMap[String, Object]()
  m.put("id", r.get("id"))
  m.put("name", r.get("name"))
  m.put("doubled", java.lang.Double.valueOf(r.get("value").toDouble * 2))
  m
}.asJava
Dw.write("smoke_out", out)
Dw.tempSave("smoke_out", null)
println("roundtrip ok")
