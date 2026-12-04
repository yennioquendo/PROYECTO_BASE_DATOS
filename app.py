import streamlit as st
import psycopg2
import pandas as pd

st.set_page_config(page_title="Celusoft - Demo BD", layout="wide")
st.title("📱 Celusoft — Interfaz conectada a PostgreSQL")

# --- CONFIGURACIÓN DE CONEXIÓN ---
DB_CONFIG = {
    "host": "localhost",
    "port": 5432,
    "dbname": "PROYECTO_CELUSOFT",  # <-- Cambia esto por el nombre de tu BD de prueba
    "user": "postgres",
    "password": "12345"   # <-- Contrasenia X
}

def get_connection():
    return psycopg2.connect(**DB_CONFIG)

def run_query(query, params=None):
    conn = get_connection()
    try:
        df = pd.read_sql_query(query, conn, params=params)
        return df, None
    except Exception as e:
        return None, str(e)
    finally:
        conn.close()

def execute_action(queries_and_params):
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            for sql, params in queries_and_params:
                cur.execute(sql, params)
        conn.commit()
        return True, None
    except Exception as e:
        conn.rollback()
        return False, str(e)
    finally:
        conn.close()

# --- PESTAÑAS PRINCIPALES ---
tab1, tab2, tab3, tab4, tab5 = st.tabs([
    "Catálogo (Vista Ventas)",
    "Registrar Venta",
    "Pedidos (Encargos)",
    "Actualizar Precio",
    "Registrar Cliente"
])

with tab1:
    st.subheader("Catálogo disponible para ventas (sin precio de compra)")
    df_cat, err = run_query("SELECT * FROM v_catalogo_ventas ORDER BY productoid;")
    if err:
        st.error(f"Error al consultar vista: {err}")
    else:
        st.dataframe(df_cat, use_container_width=True)

with tab2:
    st.subheader("Registrar venta directa y descontar stock")
    with st.form("form_venta"):
        clienteid = st.number_input("ID Cliente", min_value=1, value=1)
        empleadoid = st.number_input("ID Empleado", min_value=1, value=1)
        productoid = st.number_input("ID Producto", min_value=1, value=33)
        cantidad = st.number_input("Cantidad", min_value=1, value=1)
        precio_unit = st.number_input("Precio unitario", min_value=0.01, value=140.00, step=1.0)
        metodopago = st.selectbox("Método de pago", ["QR", "Efectivo", "Transferencia", "Tarjeta"])
        enviar_venta = st.form_submit_button("Registrar Venta")

    if enviar_venta:
        subtotal = round(cantidad * precio_unit, 2)
        sql_factura = """
            INSERT INTO factura (clienteid, empleadoid, tipoventa, metodopago, total)
            VALUES (%s, %s, 'Directa', %s, %s)
            RETURNING facturaid;
        """
        conn = get_connection()
        try:
            with conn.cursor() as cur:
                cur.execute(sql_factura, (clienteid, empleadoid, metodopago, subtotal))
                nueva_factura_id = cur.fetchone()[0]
                cur.execute(
                    """
                    INSERT INTO detalle_factura (facturaid, productoid, cantidad, preciounitario, subtotal)
                    VALUES (%s, %s, %s, %s, %s);
                    """,
                    (nueva_factura_id, productoid, cantidad, precio_unit, subtotal)
                )
                cur.execute(
                    """
                    UPDATE productos
                    SET stock = stock - %s
                    WHERE productoid = %s;
                    """,
                    (cantidad, productoid)
                )
            conn.commit()
            st.success(f"Venta registrada con factura #{nueva_factura_id} y stock actualizado.")
        except Exception as e:
            conn.rollback()
            st.error(f"PostgreSQL rechazó la operación: {e}")
        finally:
            conn.close()

with tab3:
    st.subheader("Encargos / Pedidos (sin descontar stock por encargo)")
    col_a, col_b = st.columns(2)

    with col_a:
        st.markdown("**1. Nuevo pedido con anticipo**")
        with st.form("form_nuevo_pedido"):
            p_cliente = st.number_input("ID Cliente", min_value=1, value=1, key="p_cli")
            p_empleado = st.number_input("ID Empleado", min_value=1, value=1, key="p_emp")
            p_producto = st.number_input("ID Producto encargado", min_value=1, value=10, key="p_prod")
            p_cant = st.number_input("Cantidad", min_value=1, value=1, key="p_cant")
            p_total = st.number_input("Monto total", min_value=1.0, value=1200.00, step=10.0, key="p_tot")
            p_anticipo = st.number_input("Monto anticipo", min_value=0.0, value=600.00, step=10.0, key="p_ant")
            crear_ped = st.form_submit_button("Crear Pedido")

        if crear_ped:
            saldo = round(p_total - p_anticipo, 2)
            estado = "Completado" if saldo <= 0 else "Pendiente"
            precio_u = round(p_total / p_cant, 2)
            conn = get_connection()
            try:
                with conn.cursor() as cur:
                    cur.execute(
                        """
                        INSERT INTO pedidos (clienteid, empleadoid, monto_total, monto_anticipo, saldo_pendiente, estado_venta)
                        VALUES (%s, %s, %s, %s, %s, %s)
                        RETURNING pedidoid;
                        """,
                        (p_cliente, p_empleado, p_total, p_anticipo, saldo, estado)
                    )
                    nuevo_ped_id = cur.fetchone()[0]
                    cur.execute(
                        """
                        INSERT INTO detalle_pedido (pedidoid, productoid, cantidad, precio_unitario, subtotal)
                        VALUES (%s, %s, %s, %s, %s);
                        """,
                        (nuevo_ped_id, p_producto, p_cant, precio_u, p_total)
                    )
                conn.commit()
                st.success(f"Pedido #{nuevo_ped_id} creado (saldo pendiente: {saldo}). Stock intacto.")
            except Exception as e:
                conn.rollback()
                st.error(f"Error al crear pedido: {e}")
            finally:
                conn.close()

    with col_b:
        st.markdown("**2. Completar saldo de pedido**")
        with st.form("form_liquidar"):
            ped_id_liq = st.number_input("ID Pedido a completar", min_value=1, value=3, key="liq_id")
            liq_btn = st.form_submit_button("Completar Saldo")

        if liq_btn:
            ok, err = execute_action([(
                """
                UPDATE pedidos
                SET monto_anticipo = monto_total,
                    saldo_pendiente = 0.00,
                    estado_venta = 'Completado'
                WHERE pedidoid = %s;
                """,
                (ped_id_liq,)
            )])
            if ok:
                st.success(f"Pedido #{ped_id_liq} marcado como Completado con saldo 0.00.")
            else:
                st.error(f"Error al completar saldo: {err}")

    df_ped, err_ped = run_query("SELECT * FROM pedidos ORDER BY pedidoid DESC;")
    if not err_ped:
        st.dataframe(df_ped, use_container_width=True)

with tab4:
    st.subheader("Actualizar precio de venta de un producto")
    with st.form("form_precio"):
        prod_id_prec = st.number_input("ID Producto", min_value=1, value=38, key="pr_id")
        nuevo_precio = st.number_input("Nuevo precio de venta", min_value=0.01, value=180.00, step=1.0, key="pr_val")
        upd_precio = st.form_submit_button("Actualizar Precio")

    if upd_precio:
        ok, err = execute_action([(
            "UPDATE productos SET precio_venta = %s WHERE productoid = %s;",
            (nuevo_precio, prod_id_prec)
        )])
        if ok:
            st.success(f"Precio del producto #{prod_id_prec} actualizado a {nuevo_precio}.")
        else:
            st.error(f"Error al actualizar precio: {err}")

    df_pr, err_pr = run_query("SELECT productoid, nombre, precio_compra, precio_venta, stock FROM productos ORDER BY productoid;")
    if not err_pr:
        st.dataframe(df_pr, use_container_width=True)


with tab5:
    st.subheader("Registrar nuevo cliente")
    with st.form("form_cliente"):
        nombre = st.text_input("Nombre*")
        apellido = st.text_input("Apellido")
        ci = st.text_input("CI / Documento")
        telefono1 = st.text_input("Teléfono 1")
        telefono2 = st.text_input("Teléfono 2 (opcional)")
        guardar_cli = st.form_submit_button("Guardar Cliente")

    if guardar_cli:
        if not nombre.strip():
            st.warning("Por favor ingresa al menos el nombre del cliente.")
        else:
            sql_cli = """
                INSERT INTO clientes (nombre, apellido, ci, telefono1, telefono2)
                VALUES (%s, %s, %s, %s, %s)
                RETURNING clienteid;
            """
            params_cli = (
                nombre.strip(),
                apellido.strip() or None,
                ci.strip() or None,
                telefono1.strip() or None,
                telefono2.strip() or None,
            )
            conn = get_connection()
            try:
                with conn.cursor() as cur:
                    cur.execute(sql_cli, params_cli)
                    nuevo_cli_id = cur.fetchone()[0]
                conn.commit()
                st.success(f"Cliente registrado con ID #{nuevo_cli_id}. Ya puedes usar este ID en Registrar Venta o Pedidos.")
            except Exception as e:
                conn.rollback()
                st.error(f"Error al registrar cliente: {e}")
            finally:
                conn.close()

    df_cli, err_cli = run_query("SELECT * FROM clientes ORDER BY clienteid DESC;")
    if not err_cli:
        st.dataframe(df_cli, use_container_width=True)

