import { writeFileSync } from "node:fs";
import { Diagram } from "file:///D:/drawio-ai-kit/src/builder.mjs";
import {
  band,
  box,
  endpoint,
  frame,
  icon,
  ossBox,
  renderTree,
  stage,
} from "file:///D:/drawio-ai-kit/src/layout-engine.mjs";


const output = process.argv[2];
if (!output) {
  throw new Error("Usage: node build_vertical_architecture.mjs <output.drawio>");
}

const d = new Diagram("pipeline");

const sourceStage = stage(
  "source_stage",
  0,
  "1. Nguồn dữ liệu giao dịch",
  [
    endpoint("csv", "CSV simulator<br>user_events + inventory", { w: 210, h: 66 }),
    ossBox("postgres", "PostgreSQL<br>2 bảng nguồn - WAL logical", { w: 220, h: 66 }),
  ],
  { dir: "row", gap: 52, pad: 16, header: 28 },
);

const cdcStage = stage(
  "cdc_stage",
  1,
  "2. Thu nhận thay đổi",
  [
    ossBox("kafka", "Kafka<br>topic - partition - offset", { w: 220, h: 66 }),
    ossBox("debezium", "Debezium CDC<br>before - after - op", { w: 200, h: 66 }),
  ],
  { dir: "row", gap: 62, pad: 16, header: 28 },
);

const streamingStage = stage(
  "stream_stage",
  2,
  "3. Xử lý dòng và bảo toàn dữ liệu gốc",
  [
    ossBox("spark", "Spark Structured Streaming<br>parse CDC + gắn metadata", { w: 230, h: 66 }),
    ossBox("bronze", "Bronze Parquet<br>raw payload + Kafka metadata", { w: 230, h: 66 }),
  ],
  { dir: "row", gap: 42, pad: 16, header: 28 },
);

const local = frame(
  "local",
  "Môi trường cục bộ - Docker Compose",
  { dir: "col", gap: 14, pad: 18, header: 30, stroke: "#6C8EBF", fill: "#F7FAFF" },
  [sourceStage, cdcStage, streamingStage],
);

const storageStage = stage(
  "cloud_storage_stage",
  3,
  "4. Lưu trữ và truy vấn Bronze",
  [
    icon("bigquery", "gcp_bigquery", "BigQuery<br>Bronze external table"),
    icon("gcs", "gcp_cloud_storage", "Cloud Storage<br>Parquet phân vùng"),
  ],
  { dir: "row", gap: 160, pad: 16, header: 28 },
);

const transformStage = stage(
  "transform_stage",
  4,
  "5-6. Mô hình hóa và phục vụ phân tích",
  [
    box("staging", "Staging<br>parse và ép kiểu", { w: 170, h: 62, fill: "#F5F5F5", stroke: "#777777" }),
    box("silver", "Silver<br>nhất quán + khử trùng", { w: 180, h: 62, fill: "#EAF2F8", stroke: "#5B8DB8" }),
    box("gold", "Gold<br>KPI sẵn sàng phân tích", { w: 190, h: 62, fill: "#FFF2CC", stroke: "#D6B656" }),
    icon("looker", "gcp_data_studio", "Looker Studio<br>Dashboard Gold"),
  ],
  { dir: "row", gap: 22, pad: 16, header: 28 },
);

const cloud = frame(
  "gcp_project",
  "Google Cloud project",
  {
    dir: "col",
    gap: 14,
    pad: 18,
    header: 30,
    stroke: "#4285F4",
    fill: "#F8FBFF",
    cornerIcon: "gcp_project",
  },
  [storageStage, transformStage],
);

const operations = band(
  "operations",
  "Điều phối, kiểm thử và tái lập",
  [
    ossBox("airflow", "Airflow<br>2 DAG local và GCP", { w: 210, h: 62 }),
    ossBox("quality", "Kiểm tra chất lượng<br>validate Bronze + dbt test", { w: 230, h: 62 }),
    ossBox("docker", "Docker Compose<br>tái lập môi trường local", { w: 220, h: 62 }),
  ],
  { gap: 28, pad: 16, header: 28 },
);

const tree = frame(
  "root",
  "KIẾN TRÚC DỮ LIỆU THƯƠNG MẠI ĐIỆN TỬ - POC",
  { dir: "col", gap: 18, pad: 20, header: 32, stroke: "#444444", fill: "#FFFFFF" },
  [local, cloud, operations],
);

renderTree(d, tree, [40, 50]);

for (const [from, to] of [
  ["csv", "postgres"],
  ["postgres", "debezium"],
  ["debezium", "kafka"],
  ["kafka", "spark"],
  ["spark", "bronze"],
  ["bronze", "gcs"],
  ["gcs", "bigquery"],
  ["bigquery", "staging"],
  ["staging", "silver"],
  ["silver", "gold"],
  ["gold", "looker"],
]) {
  d.link(from, to, "", { flow: true });
}

const validation = d.validate();
console.log(JSON.stringify({
  ok: validation.ok,
  errors: validation.errors,
  warnings: validation.warnings,
  advice: validation.audit.advice,
}, null, 2));

writeFileSync(output, d.mxfile("Ecom ETL - kiến trúc dọc"));
