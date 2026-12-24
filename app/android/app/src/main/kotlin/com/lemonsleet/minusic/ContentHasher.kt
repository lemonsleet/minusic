package com.lemonsleet.minusic

import java.io.InputStream
import java.security.MessageDigest

object ContentHasher {
    fun identity(input: InputStream): Pair<String, String> {
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(64 * 1024)
        while (true) {
            val count = input.read(buffer)
            if (count < 0) break
            if (count > 0) digest.update(buffer, 0, count)
        }
        val hash = digest.digest().joinToString("") { "%02x".format(it) }
        return "content-sha256:$hash" to hash
    }
}
