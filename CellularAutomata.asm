.eqv BOARD_SIDE 12 # actual board dimensions
.eqv VISIBLE_SIDE 10 #visible board dimensions
.eqv BOARD_BYTES 144 # total bytes per board
.eqv CELLS_TO_PLACE 12 # number of starting living cells

.data
# Allocate memory for both boards
board_a: .space BOARD_BYTES
board_b: .space BOARD_BYTES
# store the addresses of the current and next boards
current_board: .word 0
next_board: .word 0

# colony statistics
generation: .word 0 # current generation number
population: .word 0 # current number of living cells
largest_population: .word 0 # highest population reached
generations_completed: .word 0 # Total generations completed
score: .word 0 # Accumulated game score
test_pattern: # Starting coordinates for the 12 test pattern cells
    .asciz "232425323334666768757677"


.text
.globl main

# ---------------------------------------------------------
# main
# Initializes the colony and repeatedly dispatches menu choices.
#
# Arguments:
#     none
#
# Returns:
#     none; exits through a RARS environment call
#
# Modifies:
#     a0, a7, t0
#
# Stack frame:
#     none
# ---------------------------------------------------------
main:
    call reset_colony

menu_loop:
    
    j exit

# ---------------------------------------------------------
# reset_colony
# Clears both boards, selects board_a as current, selects board_b
# as next, and resets all statistics.
# ---------------------------------------------------------
reset_colony:
    addi sp, sp, -16
    sw ra, 12(sp)

    la a0, board_a
    call clear_board

    la a0, board_b
    call clear_board

    la t0, current_board
    la a0, board_a
    sw a0, 0(t0)

    la t0, next_board
    la a0, board_b
    sw a0, 0(t0)

    la t0, generation
    sw zero, 0(t0)

    la t0, population
    sw zero, 0(t0)

    la t0, largest_population
    sw zero, 0(t0)

    la t0, generations_completed
    sw zero, 0(t0)

    la t0, score
    sw zero, 0(t0)

    lw ra, 12(sp)
    addi sp, sp, 16
ret
# ---------------------------------------------------------
# clear_board
# Sets all 144 byte locations in one 12 x 12 board to zero.
# ---------------------------------------------------------
clear_board:
mv t0, a0 #Copy starting board address
li t1, BOARD_BYTES #Initialize remaining byte counter

clear_loop:
  beq t1, zero, clear_done # Exit when all bytes are cleared
  sb zero, 0(t0) # Set current cell to zero
  addi t0, t0, 1 # Move to the next byte 
  addi t1, t1, -1 # Decrease remaining byte counter
  j clear_loop # Repeat the clearing process
  
clear_done:
ret

# ---------------------------------------------------------
# load_test_pattern
# Clears the colony, decodes twelve row-column digit pairs from
# test_pattern, places them on board_a, and initializes population.
# ---------------------------------------------------------
load_test_pattern:

ret

# ---------------------------------------------------------
# create_colony
# Clears the colony and repeatedly requests coordinates until
# exactly twelve distinct valid living cells have been placed.
# ---------------------------------------------------------
create_colony:

ret

# ---------------------------------------------------------
# place_cell
# Validates a visible row and column and places one living byte
# if the requested location is valid and currently empty.
# ---------------------------------------------------------
place_cell:

ret

# ---------------------------------------------------------
# run_simulation
# Validates a requested generation count, repeatedly calculates
# new boards, swaps board pointers, and updates all statistics.
# ---------------------------------------------------------
run_simulation:

ret

# ---------------------------------------------------------
# display_board
# Displays the current generation number, current population,
# and the visible 10 x 10 portion of a board.
# ---------------------------------------------------------
display_board:

ret

# ---------------------------------------------------------
# count_neighbors
# Counts the eight living cells surrounding one visible cell.
# The invisible border makes all eight byte addresses valid.
# ---------------------------------------------------------
count_neighbors:

ret

# ---------------------------------------------------------
# calculate_generation
# Clears the next board, processes all visible cells with nested
# loops, calls count_neighbors, and writes the complete next state.
# ---------------------------------------------------------
calculate_generation:

ret

# ---------------------------------------------------------
# count_population
# Counts living cells in the visible 10 x 10 portion of a board.
# ---------------------------------------------------------
count_population:

ret

# ---------------------------------------------------------
# display_statistics
# Displays generation, population, largest population, completed
# generations, score, and alive or extinct status.
# ---------------------------------------------------------
display_statistics:

ret
   
# ---------------------------------------------------------
# Exit the program
# ---------------------------------------------------------
exit:
    li a7, 10
    ecall
