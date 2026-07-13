# Báo cáo LaTeX Ecom ETL

Bộ source sử dụng quy cách trình bày từ mẫu `~/projects/NMATTT/baocao` và gồm
sáu chương kỹ thuật về pipeline Ecom ETL.

## Biên dịch

```bash
cd /home/ddb11/ecom-etl/baocao
latexmk -xelatex -interaction=nonstopmode -halt-on-error main.tex
```

Dọn các tệp trung gian bằng `latexmk -c`.

Ảnh được tham chiếu từ `../outputs` và `../docs/images`, vì vậy nên giữ nguyên vị
trí tương đối của thư mục `baocao` trong repository.
