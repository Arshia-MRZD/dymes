<!--
SPDX-FileCopyrightText: Copyright © 2025 The Dymes project authors

SPDX-License-Identifier: Apache-2.0
-->

# DDE Command Line Usage

## Queries

### Single message
```
--single <ulid>
```

### Range of messages
```
-S / --range-start-time <start_time>
-E / --range_end-time <end_time>
-s / --range-start-id <start_ulid>
-e / --range_end-id <end_ulid>
```

### Correlation chain
```
-c / --correlation <tail_ulid>
```

## Filters

### Routing masks

```
-n / --narrowing <routing_mask>
-w / --widening <routing_mask>
```

### KV filters

```
-k / --kv <keyval>
```
> Spaces are significant

### Output
```
-o / --output <str>
```

### Append flag
```
-a / --append
```

```shell

dymes_dde --single 01K7068MQWRDT23X6TK4QCT5NS
dymes_dde --correlation 01K7068MQWRDT23X6TK4QCT5NT
dymes_dde --start sod --end now
dymes_dde --start sod -o out.json --append

```
