from airflow.sdk import dag, task, get_current_context
from airflow.providers.standard.operators.empty import EmptyOperator
import pendulum      

@dag(
    dag_id="practice_1222",
    schedule="@daily",
    start_date=pendulum.datetime(2026,12,22, tz="Asia/Seoul"),
    catchup=False
    )

def basic_branch():
    @task(task_id="get_date")
    def get_date():
        print("B: 함수 안쪽 실행됨")
        return get_current_context()[ "ds" ]

    @task.branch(task_id="check_month")
    def check_month_end(date):
        if date pendulum.parse(date).days_in_month == date pendulum.parse(date).add(days=1).day:
            return "normal_day"
        else:
            return "month_end"

    @task.bash(task_id="month_end")
    def month_end(date):
        return f"echo '{date} 월말 결산 시작'"

    normal_day = EmptyOperator(task_id="normal_day")
    done = EmptyOperator(task_id="done", trigger_rule="min_one~")

    date = get_date()
    print("A: 바깥 줄 실행됨, date =", date)
    check_month_end(date) >> [normal_day, month_end] >> done

basic_branch()