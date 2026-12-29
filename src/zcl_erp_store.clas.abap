"! Every row this ERP writes goes through here.
"!
"! One door has two uses. A write that fails is always noticed, because it
"! raises instead of setting sy-subrc. And whoever wants to know what a
"! business step wrote has one place to look.
"!
"! Nothing here commits. The caller owns the unit of work: the OData handler
"! commits a request that succeeded and rolls back one that failed.
CLASS zcl_erp_store DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS insert_row
      IMPORTING iv_table TYPE csequence
                is_row   TYPE any
      RAISING   zcx_erp.

    "! Replaces a row that the caller has read. Asking for the row as it was
    "! keeps an update from quietly turning into an insert.
    CLASS-METHODS update_row
      IMPORTING iv_table  TYPE csequence
                is_before TYPE any
                is_after  TYPE any
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_store IMPLEMENTATION.
  METHOD insert_row.
    DATA lv_table TYPE c LENGTH 30.

    lv_table = iv_table.
    INSERT (lv_table) FROM is_row.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'DUPLICATE_ROW'
          iv_text = |{ iv_table } already has a row with this key|.
    ENDIF.
    zcl_erp_step=>note( iv_table = iv_table is_after = is_row ).
  ENDMETHOD.

  METHOD update_row.
    DATA lv_table TYPE c LENGTH 30.

    lv_table = iv_table.
    IF is_before IS INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'ROW_NOT_FOUND'
          iv_text = |{ iv_table } has no row with this key|.
    ENDIF.
* MODIFY, because the runtime cannot UPDATE a table it learns at run time
    MODIFY (lv_table) FROM is_after.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'WRITE_FAILED'
          iv_text = |{ iv_table } could not be written|.
    ENDIF.
    zcl_erp_step=>note( iv_table = iv_table is_before = is_before is_after = is_after ).
  ENDMETHOD.
ENDCLASS.
