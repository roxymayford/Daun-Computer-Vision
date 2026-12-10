# Ringkasan Agregat Hasil (`ml/kd/results/`)

- Acuan Teacher YOLO26s `mAP50:95` (val): `0.7440`
- Acuan Pembanding YOLO26n `mAP50:95` (val): `0.7534`

## Experiments E1–E4 (Val & Test Evaluation)

| Exp | Backbone | Seeds | Val mAP@0.5 | Val mAP@0.5:0.95 | Ret vs Teacher | Ret vs YOLO26n | Test mAP@0.5 | Test mAP@0.5:0.95 | Neg FPR@0.35 | Neg FPR@0.65 | Params (M) | GFLOPs | FP16 (ms) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| E1 | ghostnet_100 | 1 | 0.9355 ± 0.0000 | 0.8771 ± 0.0000 | 1.1788 | 1.1642 | 0.9531 | 0.8653 | 0.4667 | 0.0083 | 8.73 | 92.98 | 38.11 |
| E1 | mobilenetv3_large_100 | 1 | 0.9422 ± 0.0000 | 0.8795 ± 0.0000 | 1.1821 | 1.1675 | 0.9525 | 0.8574 | 0.3167 | 0.0333 | 10.97 | 95.03 | 30.96 |
| E1 | resnet18 | 1 | 0.9349 ± 0.0000 | 0.8619 ± 0.0000 | 1.1585 | 1.1441 | 0.9469 | 0.8253 | 0.6667 | 0.0333 | 19.12 | 121.48 | 26.12 |
| E1 | resnet50 | 1 | 0.9354 ± 0.0000 | 0.8607 ± 0.0000 | 1.1568 | 1.1425 | 0.9503 | 0.8258 | 0.5833 | 0.0250 | 32.14 | 160.80 | 32.02 |
| E2 | ghostnet_100 | 1 | 0.9337 ± 0.0000 | 0.8751 ± 0.0000 | 1.1762 | 1.1616 | 0.9537 | 0.8641 | 0.4250 | 0.0083 | 8.73 | 92.98 | 26.83 |
| E3 | ghostnet_100 | 1 | 0.9378 ± 0.0000 | 0.8782 ± 0.0000 | 1.1804 | 1.1658 | 0.9624 | 0.8707 | 0.4417 | 0.0083 | 8.73 | 92.98 | 34.65 |
| E4 | ghostnet_100 | 1 | 0.9335 ± 0.0000 | 0.8742 ± 0.0000 | 1.1750 | 1.1605 | 0.9496 | 0.8573 | 0.4000 | 0.0083 | 8.73 | 92.98 | 27.35 |
| E4 | mobilenetv3_large_100 | 1 | 0.9385 ± 0.0000 | 0.8771 ± 0.0000 | 1.1788 | 1.1642 | 0.9474 | 0.8526 | 0.3500 | 0.0167 | 10.97 | 95.03 | 25.56 |
| E4 | resnet18 | 1 | 0.9285 ± 0.0000 | 0.8564 ± 0.0000 | 1.1511 | 1.1368 | 0.9483 | 0.8267 | 0.6333 | 0.0083 | 19.12 | 121.48 | 20.43 |
| E4 | resnet50 | 1 | 0.9317 ± 0.0000 | 0.8607 ± 0.0000 | 1.1568 | 1.1425 | 0.9425 | 0.8280 | 0.5000 | 0.0167 | 32.14 | 160.80 | 28.08 |

## Phase 6: Domain Adaptation (Field Test)

| Model | Condition | Shots | Split | mAP@0.5 | mAP@0.5:0.95 |
|---|---|---:|---|---:|---:|
| teacher_yolo26s | zero_shot | 0 | field_test | 0.6117 | 0.3347 |
| E1_ghostnet_100 | zero_shot | 0 | field_test | 0.7316 | 0.4563 |
| E1_ghostnet_100 | few_shot | 5 | field_test | 0.6248 | 0.3746 |
| E1_ghostnet_100 | few_shot | 10 | field_test | 0.6557 | 0.4070 |
| E1_ghostnet_100 | few_shot | 20 | field_test | 0.6369 | 0.4132 |
| KD_ghostnet_100 | zero_shot | 0 | field_test | 0.7074 | 0.4343 |
| KD_ghostnet_100 | few_shot | 5 | field_test | 0.6035 | 0.3629 |
| KD_ghostnet_100 | few_shot | 10 | field_test | 0.5800 | 0.3397 |
| KD_ghostnet_100 | few_shot | 20 | field_test | 0.6513 | 0.4192 |

## Phase 7: Base / Novel Few-Shot Classification (E6)

| Backbone | Seed | Split | Shots | Tau | Unknown AUROC | Add-Class (ms) | Base Acc Before | Base Acc After | Novel Acc |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|
| ghostnet_100 | 0 | test | 1 | 0.9000 | 0.9641 | 16692.86 | 0.6608 | 0.6459 | 0.0968 |
| ghostnet_100 | 0 | test | 5 | 0.9000 | 0.9641 | 16650.89 | 0.6608 | 0.6359 | 0.2419 |
| ghostnet_100 | 0 | test | 10 | 0.9000 | 0.9641 | 16653.38 | 0.6608 | 0.5910 | 0.2984 |

## Phase 7: LiteRT Export & Parity

| File | Converter | TFLite (MB) | Checked Images | Cls Max Abs Diff | Box Max Abs Diff | Embed Mean Cosine |
|---|---|---:|---:|---:|---:|---:|
| student_ghostnet_100_e6_fp32.tflite | litert_torch | 37.1901 | 50 | 7.2e-05 | 2.8e-05 | 1.0 |
