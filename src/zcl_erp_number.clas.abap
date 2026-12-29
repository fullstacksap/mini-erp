"! Document numbers.
"!
"! CL_NUMBERRANGE_RUNTIME hands out the next number, as on a system. Here it
"! counts in memory and starts at 1 again after a restart, while documents
"! stay in the database. ZNRLV therefore remembers the last number that was
"! used, and numbers at or below it are drawn and thrown away.
"!
"! A step that is rolled back leaves a gap. That is normal for document
"! numbers: a gap is harmless, a number used twice is not.
CLASS zcl_erp_number DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES ty_number TYPE c LENGTH 10.

    CONSTANTS: BEGIN OF c_range,
                 order    TYPE znriv-object VALUE 'ORDER',
                 delivery TYPE znriv-object VALUE 'DELIVERY',
                 billing  TYPE znriv-object VALUE 'BILLING',
                 matdoc   TYPE znriv-object VALUE 'MATDOC',
                 journal  TYPE znriv-object VALUE 'JOURNAL',
                 step     TYPE znriv-object VALUE 'STEP',
               END OF c_range.

    CLASS-METHODS next
      IMPORTING iv_object        TYPE znriv-object
      RETURNING VALUE(rv_number) TYPE ty_number
      RAISING   zcx_erp.
  PRIVATE SECTION.
    CLASS-METHODS draw
      IMPORTING iv_object      TYPE znriv-object
      RETURNING VALUE(rv_draw) TYPE i
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_number IMPLEMENTATION.
  METHOD next.
    DATA ls_range     TYPE znriv.
    DATA ls_before    TYPE znrlv.
    DATA ls_after     TYPE znrlv.
    DATA lv_level     TYPE i.
    DATA lv_candidate TYPE i.
    DATA lv_from      TYPE i.
    DATA lv_to        TYPE i.

    SELECT SINGLE * FROM znriv INTO ls_range
      WHERE mandt = sy-mandt AND object = iv_object.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_NUMBER_RANGE'
          iv_text = |There is no number range { iv_object }|.
    ENDIF.
    lv_from = ls_range-fromnumber.
    lv_to = ls_range-tonumber.

    SELECT SINGLE * FROM znrlv INTO ls_before
      WHERE mandt = sy-mandt AND object = iv_object.
    IF sy-subrc = 0.
      lv_level = ls_before-nrlevel.
    ELSE.
      CLEAR ls_before.
      lv_level = lv_from - 1.
    ENDIF.

    DO.
      lv_candidate = lv_from - 1 + draw( iv_object ).
      IF lv_candidate > lv_level.
        EXIT.
      ENDIF.
    ENDDO.
    IF lv_candidate > lv_to.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NUMBER_RANGE_FULL'
          iv_text = |Number range { iv_object } is used up|.
    ENDIF.

    rv_number = |{ lv_candidate }|.
    ls_after-mandt = sy-mandt.
    ls_after-object = iv_object.
    ls_after-nrlevel = rv_number.
    IF ls_before IS INITIAL.
      zcl_erp_store=>insert_row( iv_table = 'ZNRLV' is_row = ls_after ).
    ELSE.
      zcl_erp_store=>update_row( iv_table  = 'ZNRLV'
                                 is_before = ls_before
                                 is_after  = ls_after ).
    ENDIF.
  ENDMETHOD.

  METHOD draw.
    DATA lv_object TYPE cl_numberrange_runtime=>nr_object.
    DATA lv_number TYPE cl_numberrange_runtime=>nr_number.
    DATA lx_error  TYPE REF TO cx_static_check.

* the prefix keeps our objects apart from everybody else's
    lv_object = |ZE{ iv_object }|.
    TRY.
        cl_numberrange_runtime=>number_get(
          EXPORTING
            nr_range_nr = '01'
            object      = lv_object
          IMPORTING
            number      = lv_number ).
      CATCH cx_static_check INTO lx_error.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'NO_NUMBER'
            iv_text = lx_error->get_text( ).
    ENDTRY.
    rv_draw = lv_number.
  ENDMETHOD.
ENDCLASS.
