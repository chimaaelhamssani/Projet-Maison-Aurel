package ma.aurel;

import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;
import org.springframework.stereotype.Component;

@Component
public class CatalogCache {
  private static final long TTL_MILLIS = 5 * 60 * 1000L;
  private record Entry(Object value, long expiresAt) {}
  private final ConcurrentHashMap<String, Entry> entries = new ConcurrentHashMap<>();

  @SuppressWarnings("unchecked")
  public <T> T get(String key, Supplier<T> loader) {
    long now = System.currentTimeMillis();
    Entry entry = entries.get(key);
    if (entry != null && entry.expiresAt() > now) return (T) entry.value();
    T value = loader.get();
    entries.put(key, new Entry(value, now + TTL_MILLIS));
    return value;
  }

  public void evict(String key) {
    entries.remove(key);
  }

  public void evictAll() {
    entries.clear();
  }
}
