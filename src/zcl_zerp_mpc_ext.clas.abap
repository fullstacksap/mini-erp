CLASS zcl_zerp_mpc_ext DEFINITION PUBLIC INHERITING FROM zcl_zerp_mpc CREATE PUBLIC.
  PUBLIC SECTION.
* an order and its items in one request
    TYPES: BEGIN OF ts_salesorder_deep.
        INCLUDE TYPE zcl_zerp_mpc=>ts_salesorder.
    TYPES:
      to_items TYPE STANDARD TABLE OF zcl_zerp_mpc=>ts_salesorderitem WITH DEFAULT KEY,
      END OF ts_salesorder_deep.
ENDCLASS.

CLASS zcl_zerp_mpc_ext IMPLEMENTATION.
ENDCLASS.
