<?php
// dw.php - DataWibble pack shim for PHP (MIT). Auto-prepended in the pack image.
//
// Tables move between notebook languages as Parquet files in the shared workspace
// (<workspace>/.dw/exchange/<name>.parquet) through the image's `dw-exchange` tool.
//
//   $rows = DW::read('orders');        // list of associative arrays
//   DW::write('totals', $rows);        // -> totals.parquet
//   DW::tempSave('totals');            // -> ~temp.totals (scoped token only)
//   DW::tempLoad('orders');            // ~temp.orders -> orders.parquet

if (!class_exists('DW')) {
    final class DW
    {
        private static function run(array $argv, ?string $stdin = null): string
        {
            $spec = [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
            $proc = proc_open(array_merge(['dw-exchange'], $argv), $spec, $pipes);
            if (!is_resource($proc)) {
                throw new RuntimeException('dw: cannot start dw-exchange');
            }
            if ($stdin !== null) {
                fwrite($pipes[0], $stdin);
            }
            fclose($pipes[0]);
            $out = stream_get_contents($pipes[1]);
            $err = stream_get_contents($pipes[2]);
            fclose($pipes[1]);
            fclose($pipes[2]);
            if (proc_close($proc) !== 0) {
                throw new RuntimeException(trim($err) ?: 'dw-exchange failed');
            }
            return $out;
        }

        /** @return array<int, array<string, mixed>> */
        public static function read(string $name): array
        {
            return json_decode(self::run(['read', $name, '--format', 'json']), true, 512, JSON_THROW_ON_ERROR);
        }

        /** @param iterable<array<string, mixed>> $rows */
        public static function write(string $name, iterable $rows): void
        {
            $list = [];
            foreach ($rows as $r) {
                $list[] = $r;
            }
            self::run(['write', $name, '--format', 'json'], json_encode($list, JSON_THROW_ON_ERROR | JSON_PRESERVE_ZERO_FRACTION));
        }

        public static function tempSave(string $name, ?string $table = null): void
        {
            self::run(array_merge(['temp-save', $name], $table ? ['--table', $table] : []));
        }

        public static function tempLoad(string $table, ?string $name = null): void
        {
            self::run(array_merge(['temp-load', $table], $name ? ['--name', $name] : []));
        }

        public static function path(string $name): string
        {
            return trim(self::run(['path', $name]));
        }
    }
}
