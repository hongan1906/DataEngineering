from pathlib import Path

import pytest


def test_dag_loads_with_the_right_order():
    pytest.importorskip("airflow.models")  # not "airflow": the project folder has the same name
    from airflow.models.dagbag import DagBag

    bag = DagBag(str(Path(__file__).parents[1] / "airflow" / "dags"), include_examples=False)
    assert not bag.import_errors
    dag = bag.dags["finnish_port_calls"]
    order = [t.task_id for t in dag.topological_sort()]
    assert order == ["download", "load_silver", "dbt_build", "report"]
