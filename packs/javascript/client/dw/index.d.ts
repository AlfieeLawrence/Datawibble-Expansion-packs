export type Row = Record<string, unknown>;
/** Read exchange table `name` (<workspace>/.dw/exchange/<name>.parquet) as plain objects. */
export function read<T extends Row = Row>(name: string): T[];
/** Write rows to exchange table `name` as Parquet. */
export function write(name: string, rows: Iterable<Row>): void;
/** Push exchange table `name` to the ~temp session store (as `table`, default `name`). */
export function tempSave(name: string, table?: string): void;
/** Pull ~temp.<table> into exchange table `name` (default `table`). */
export function tempLoad(table: string, name?: string): void;
/** Path of the Parquet file for `name`. */
export function path(name: string): string;
/** Names of the exchange tables in this workspace. */
export function list(): string[];
