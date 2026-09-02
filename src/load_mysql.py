from pathlib import Path
import pandas as pd
from sqlalchemy import URL, create_engine

# 项目原始数据目录
RAW = Path("data/raw")

# 本项目直接在 PyCharm 中运行，因此使用 input() 输入密码
# 注意：input() 会在 Run 控制台显示输入内容，不要在录屏、截图中暴露密码
db_password = input("请输入 MySQL 密码：")

# 使用 URL.create 构造连接信息，密码中包含 @、#、: 等特殊字符也能正常处理
connection_url = URL.create(
    drivername="mysql+pymysql",
    username="root",
    password=db_password,
    host="127.0.0.1",
    port=3306,
    database="olist_analysis",
)
engine = create_engine(connection_url)

# CSV 文件名与 MySQL 表名的对应关系
files = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
    "geolocation": "olist_geolocation_dataset.csv",
    "category_translation": "product_category_name_translation.csv",
}

for table_name, file_name in files.items():
    # 逐张读取 CSV
    df = pd.read_csv(RAW / file_name)

    # 写入 MySQL。replace 只适用于首次导入或确认可以覆盖时
    df.to_sql(
        table_name,
        engine,
        if_exists="replace",
        index=False,
        chunksize=5000,
    )
    print(f"{table_name}: {len(df):,} 行")