<!--
SPDX-FileCopyrightText: Copyright © 2025 The Dymes project authors

SPDX-License-Identifier: Apache-2.0
-->

# DDI Command Line Usage

## Optional CLI Args

### Input file name (will use piped input if left blank)
```
-i / --input <str>
```

### Starting ULID
```
-s / --start <str>
```

### Dymes Host Name
```
-H / --host <str>
```

### Dymes Port Number
```
-p / --port <u16>
```

```shell

dymes_ddi -i messages.json
dymes_ddi -i messages.json -H 127.0.0.1 -p 6511
cat messages.json | dymes_ddi
cat messages.json | dymes_ddi --start 01K7068MQWRDT23X6TK4QCT5NS

```
