# Báo cáo LaTeX Ecom ETL

Bộ source này sử dụng cấu trúc và quy cách trình bày từ mẫu
`~/projects/NMATTT/baocao`, nhưng nội dung được tổ chức lại cho người đọc chưa có
kiến thức Data Engineering.

## Biên dịch

```bash
cd /home/ddb11/ecom-etl/baocao
xelatex -interaction=nonstopmode main.tex
bibtex main
xelatex -interaction=nonstopmode main.tex
xelatex -interaction=nonstopmode main.tex
```

Ảnh được tham chiếu từ `../outputs` và `../docs/images`, vì vậy nên giữ nguyên vị
trí tương đối của thư mục `baocao` trong repository.
