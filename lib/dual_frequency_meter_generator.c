#include <avr/io.h>
#include <avr/interrupt.h>
#include <util/delay.h>
#include <stdio.h>

#define F_CPU 16000000UL
#define BAUD 9600
#define MYUBRR F_CPU/16/BAUD-1

// Frequency measurement
volatile uint32_t pulse_count = 0;
volatile uint8_t update_flag = 0;
volatile uint8_t measurement_interval = 0; // 0=1s, 1=0.1s, 2=0.01s

// Frequency generation
volatile uint16_t gen_frequency = 1000; // Default: 1kHz
volatile uint8_t gen_duty_cycle = 50;   // 50% duty cycle

void USART_Init(unsigned int ubrr) {
    UBRRH = (unsigned char)(ubrr>>8);
    UBRRL = (unsigned char)ubrr;
    UCSRB = (1<<RXEN)|(1<<TXEN);
    UCSRC = (1<<URSEL)|(3<<UCSZ0);
}

void USART_Transmit(unsigned char data) {
    while (!(UCSRA & (1<<UDRE)));
    UDR = data;
}

void USART_TransmitString(char* str) {
    while(*str) USART_Transmit(*str++);
}

// Timer1: Frequency measurement (PB1)
ISR(TIMER1_OVF_vect) {
    update_flag = 1;
}

// INT0: Count pulses on PB1
ISR(INT0_vect) {
    pulse_count++;
}

// Timer2: Frequency generation (PB2)
ISR(TIMER2_COMP_vect) {
    PORTB ^= (1 << PB2); // Toggle PB2
}

void set_measurement_interval(uint8_t interval) {
    measurement_interval = interval;
    TCNT1 = 0;
    switch(interval) {
        case 0: TCCR1B = (1<<CS12); break; // 1s (256 prescaler)
        case 1: TCCR1B = (1<<CS11)|(1<<CS10); break; // 0.1s (64 prescaler)
        case 2: TCCR1B = (1<<CS11); break; // 0.01s (8 prescaler)
    }
}

void set_generator_frequency(uint16_t freq) {
    gen_frequency = freq;
    uint16_t top = (F_CPU / (2 * freq)) - 1;
    OCR2 = top; // Set Timer2 compare value
}

void init_frequency_generator() {
    DDRB |= (1 << PB2); // Set PB2 as output
    // Timer2 in CTC mode, toggle PB2 on compare match
    TCCR2 = (1<<WGM21) | (1<<COM20) | (1<<CS20); // No prescaler
    set_generator_frequency(gen_frequency);
}

void init_frequency_counter() {
    set_measurement_interval(0);
    TIMSK = (1<<TOIE1);
    GICR = (1<<INT0);
    MCUCR = (1<<ISC00)|(1<<ISC01);
}

int main(void) {
    USART_Init(MYUBRR);
    init_frequency_counter();
    init_frequency_generator();
    sei();

    char buffer[50];
    uint16_t last_gen_freq = 0;

    while(1) {
        if (update_flag) {
            cli();
            uint32_t count = pulse_count;
            pulse_count = 0;
            sei();
            update_flag = 0;

            float measured_freq;
            switch(measurement_interval) {
                case 0: measured_freq = count / 1.0; break;
                case 1: measured_freq = count / 0.1; break;
                case 2: measured_freq = count / 0.01; break;
            }

            // Format: "MEAS:1234.56,GEN:1000.00"
            sprintf(buffer, "MEAS:%.2f,GEN:%d\n", measured_freq, gen_frequency);
            USART_TransmitString(buffer);
        }

        // Check for serial commands (e.g., to change generated frequency)
        if (UCSRA & (1<<RXC)) {
            char cmd = UDR;
            if (cmd == '0') set_measurement_interval(0);
            else if (cmd == '1') set_measurement_interval(1);
            else if (cmd == '2') set_measurement_interval(2);
            else if (cmd >= '0' && cmd <= '9') {
                // Example: 'F1000' sets generator to 1kHz
                if (cmd == 'F') {
                    uint16_t new_freq = 0;
                    while (UCSRA & (1<<RXC)) {
                        char c = UDR;
                        if (c >= '0' && c <= '9') {
                            new_freq = new_freq * 10 + (c - '0');
                        } else break;
                    }
                    if (new_freq > 0) set_generator_frequency(new_freq);
                }
            }
        }
    }
}