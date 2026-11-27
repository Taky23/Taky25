package hu.taky.gtanaplo

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class Session(val start: Long, val end: Long) {
    val dur: Long get() = end - start
}

class TimeStore(ctx: Context) {
    private val p = ctx.getSharedPreferences("time", Context.MODE_PRIVATE)

    var runningStart: Long
        get() = p.getLong("start", 0L)
        set(v) { p.edit().putLong("start", v).apply() }

    var limitMin: Int
        get() = p.getInt("limit", 0)
        set(v) { p.edit().putInt("limit", v).apply() }

    fun sessions(): List<Session> = try {
        val a = JSONArray(p.getString("sessions", "[]"))
        (0 until a.length()).map {
            val o = a.getJSONObject(it)
            Session(o.getLong("s"), o.getLong("e"))
        }
    } catch (e: Exception) {
        emptyList()
    }

    private fun write(list: List<Session>) {
        val a = JSONArray()
        list.forEach { a.put(JSONObject().put("s", it.start).put("e", it.end)) }
        p.edit().putString("sessions", a.toString()).apply()
    }

    fun add(s: Session) = write(sessions() + s)

    fun remove(s: Session) = write(sessions().filterNot { it == s })
}
